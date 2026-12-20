#!/usr/bin/env python3
"""Independent OpenCV fixtures for the MD-8 acceptance tests (Tester).

Writes <name>.pgm.gz (noise-free 8-bit frame, 1280x720 unless stated) and
<name>.json (intrinsics, ground-truth marker corners / poses, robot floor
position and what OpenCV's own ArUco detector finds after adding the same
kind of noise the Dart tests add). Not derived from the app's renderer or
detector: markers come from cv2.aruco.generateImageMarker and are warped
with cv2.warpPerspective at 4x supersampling, then INTER_AREA downscaled.

World: X right, Y away from the camera, Z up (metres). Camera at height
CAM_H, pitched down CAM_PITCH degrees. Run from this folder:
    python3 gen_md8.py
"""
import gzip
import json
import math

import cv2
import numpy as np

D = cv2.aruco.getPredefinedDictionary(cv2.aruco.DICT_4X4_50)
W, H = 1280, 720
FOV = 65.0
FX = (W / 2) / math.tan(math.radians(FOV / 2))
K = np.array([[FX, 0, (W - 1) / 2], [0, FX, (H - 1) / 2], [0, 0, 1]], float)
SS = 4
CAM_H = 0.80
CAM_PITCH = 10.0
MARKER_H = 0.35  # robot marker centre height

# World -> camera.
_p = math.radians(CAM_PITCH)
R_WC = np.array([[1, 0, 0],
                 [0, -math.sin(_p), -math.cos(_p)],
                 [0, math.cos(_p), -math.sin(_p)]], float)
C_W = np.array([0, 0, CAM_H], float)


def to_cam(p_w):
    return R_WC @ (np.asarray(p_w, float) - C_W)


def rot(axis, deg):
    a = np.asarray(axis, float)
    a = a / np.linalg.norm(a)
    return cv2.Rodrigues(a * math.radians(deg))[0]


def robot_axes(heading_deg, pitch_deg=0.0):
    """Robot forward, left, up (world) for a heading measured from +X
    towards +Y, tilted forward by pitch_deg about its left axis."""
    h = math.radians(heading_deg)
    f = np.array([math.cos(h), math.sin(h), 0.0])
    left = np.array([-math.sin(h), math.cos(h), 0.0])
    up = np.array([0.0, 0.0, 1.0])
    r = rot(left, pitch_deg)  # positive = nose down
    return r @ f, r @ left, r @ up


def marker_rot_world(heading_deg, face, pitch_deg=0.0, roll_deg=0.0):
    f, left, up = robot_axes(heading_deg, pitch_deg)
    z = {'front': f, 'back': -f, 'left': left, 'right': -left}[face]
    y = up
    x = np.cross(y, z)
    m = np.stack([x, y, z], axis=1)
    return m @ rot([0, 0, 1], roll_deg)  # roll about the marker normal


def marker_texture(mid, cell_px, quiet_cells, black=20, white=235,
                   body=None, body_cells=0):
    """Marker (6x6 cells), white quiet zone, optional body colour around."""
    side = 6 * cell_px
    m = cv2.aruco.generateImageMarker(D, mid, side)
    m = np.where(m > 127, white, black).astype(np.float32)
    q = int(round(quiet_cells * cell_px))
    tex = np.full((side + 2 * q, side + 2 * q), float(white), np.float32)
    tex[q:q + side, q:q + side] = m
    extent = 6 + 2 * quiet_cells
    if body is not None and body_cells > 0:
        b = int(round(body_cells * cell_px))
        t2 = np.full((tex.shape[0] + 2 * b, tex.shape[1] + 2 * b),
                     float(body), np.float32)
        t2[b:b + tex.shape[0], b:b + tex.shape[1]] = tex
        tex = t2
        extent += 2 * body_cells
    return tex, extent  # extent in cells


class Marker:
    def __init__(self, mid, size, pos_w, rot_w, quiet_cells=1.0,
                 black=20, white=235, body=None, body_cells=0):
        self.mid, self.size = mid, size
        self.pos_w = np.asarray(pos_w, float)
        self.rot_w = rot_w
        self.quiet, self.black, self.white = quiet_cells, black, white
        self.body, self.body_cells = body, body_cells

    @property
    def r_cam(self):
        return R_WC @ self.rot_w

    @property
    def t_cam(self):
        return to_cam(self.pos_w)

    def project(self, pts_m, k):
        pc = (self.r_cam @ np.asarray(pts_m, float).T).T + self.t_cam
        return np.stack([k[0, 0] * pc[:, 0] / pc[:, 2] + k[0, 2],
                         k[1, 1] * pc[:, 1] / pc[:, 2] + k[1, 2]], axis=1)

    def corners(self, k=K):
        h = self.size / 2
        return self.project([[-h, h, 0], [h, h, 0], [h, -h, 0], [-h, -h, 0]], k)


def render(markers, bg_fn, k=K, w=W, h=H, occluders=(), light=None,
           blur=0.0):
    ks = k.copy()
    ks[0, 0] *= SS
    ks[1, 1] *= SS
    ks[0, 2] = (k[0, 2] + 0.5) * SS - 0.5
    ks[1, 2] = (k[1, 2] + 0.5) * SS - 0.5
    big = bg_fn(w * SS, h * SS).astype(np.float32)
    # Far markers first.
    for m in sorted(markers, key=lambda m: -m.t_cam[2]):
        cell_px = 40
        tex, extent = marker_texture(m.mid, cell_px, m.quiet, m.black,
                                     m.white, m.body, m.body_cells)
        half = m.size / 6 * extent / 2
        dst = m.project([[-half, half, 0], [half, half, 0],
                         [half, -half, 0], [-half, -half, 0]], ks)
        n = tex.shape[0]
        src = np.array([[-0.5, -0.5], [n - 0.5, -0.5], [n - 0.5, n - 0.5],
                        [-0.5, n - 0.5]], np.float32)
        hm = cv2.getPerspectiveTransform(src, dst.astype(np.float32))
        warped = cv2.warpPerspective(tex, hm, (w * SS, h * SS),
                                     flags=cv2.INTER_LINEAR,
                                     borderMode=cv2.BORDER_CONSTANT,
                                     borderValue=0)
        mask = cv2.warpPerspective(np.ones_like(tex), hm, (w * SS, h * SS),
                                   flags=cv2.INTER_LINEAR,
                                   borderMode=cv2.BORDER_CONSTANT,
                                   borderValue=0)
        big = big * (1 - mask) + warped
    for fn in occluders:
        fn(big)
    img = cv2.resize(big, (w, h), interpolation=cv2.INTER_AREA)
    if light is not None:
        img = img * light(w, h)
    if blur > 0:
        img = cv2.GaussianBlur(img, (0, 0), blur)
    return np.clip(np.round(img), 0, 255).astype(np.uint8)


def bg_room(w, h):
    """Wall above, floor below, a few flat pieces of furniture."""
    y = np.arange(h, dtype=np.float32)[:, None] / h
    img = np.where(y < 0.45, 185 - 30 * y, 120 + 40 * (y - 0.45))
    img = np.repeat(img, w, axis=1).astype(np.float32)
    s = w / 1280
    cv2.rectangle(img, (int(40 * s), int(60 * s)), (int(220 * s), int(300 * s)), 95, -1)
    cv2.rectangle(img, (int(1050 * s), int(90 * s)), (int(1230 * s), int(330 * s)), 140, -1)
    cv2.rectangle(img, (int(1080 * s), int(120 * s)), (int(1200 * s), int(200 * s)), 60, -1)
    return img


def bg_flat(v):
    return lambda w, h: np.full((h, w), float(v), np.float32)


def add_noise(img, sigma, seed):
    rng = np.random.default_rng(seed)
    return np.clip(img + rng.normal(0, sigma, img.shape), 0, 255).astype(np.uint8)


def opencv_detect(img):
    p = cv2.aruco.DetectorParameters()
    p.cornerRefinementMethod = cv2.aruco.CORNER_REFINE_SUBPIX
    det = cv2.aruco.ArucoDetector(D, p)
    corners, ids, _ = det.detectMarkers(img)
    out = []
    if ids is not None:
        for c, i in zip(corners, ids.ravel()):
            out.append({'id': int(i), 'corners': c.reshape(4, 2).tolist()})
    return out


def robot_marker(pos_xy, heading, face, pitch=0.0, size=0.10, **kw):
    p = [pos_xy[0], pos_xy[1], MARKER_H]
    return Marker(0, size, p, marker_rot_world(heading, face, pitch), **kw)


def floor_truth(start, end, heading_start):
    """End position in the robot's start floor frame (x fwd, y left)."""
    d = np.array(end, float) - np.array(start, float)
    h = math.radians(heading_start)
    return [float(d[0] * math.cos(h) + d[1] * math.sin(h)),
            float(-d[0] * math.sin(h) + d[1] * math.cos(h))]


def save(name, img, markers, extra=None, k=K):
    with gzip.open(f'{name}.pgm.gz', 'wb', compresslevel=9) as f:
        f.write(b'P5\n%d %d\n255\n' % (img.shape[1], img.shape[0]))
        f.write(img.tobytes())
    js = {
        'fx': k[0, 0], 'fy': k[1, 1], 'cx': k[0, 2], 'cy': k[1, 2],
        'markers': [{
            'id': m.mid, 'size': m.size,
            'corners': m.corners(k).tolist(),
            'translation': m.t_cam.tolist(),
            'rotation': m.r_cam.tolist(),
        } for m in markers],
        'opencv_sigma3': opencv_detect(add_noise(img, 3.0, 7)),
    }
    if extra:
        js.update(extra)
    with open(f'{name}.json', 'w') as f:
        json.dump(js, f, indent=1)
    found = sorted(d['id'] for d in js['opencv_sigma3'])
    print(f'{name}: truth {[m.mid for m in markers]} opencv {found}')


def accuracy_cases():
    # name, face, heading, start xy, end xy, start pitch
    cases = [
        ('acc_side_20', 'right', 0, (-0.5, 2.0), (0.5, 2.0), 0),
        ('acc_side_25', 'right', 0, (-0.5, 2.5), (0.5, 2.5), 0),
        ('acc_side_30', 'right', 0, (-0.5, 3.0), (0.5, 3.0), 0),
        ('acc_toward', 'front', -90, (0.15, 3.0), (0.15, 2.0), 0),
        ('acc_away', 'back', 90, (-0.10, 2.0), (-0.10, 3.0), 0),
        ('acc_diag30', 'right', 30, (-0.45, 2.1), None, 0),
        ('acc_oblique40', 'right', -40, (-0.40, 3.0), None, 0),
        ('acc_left_face', 'left', 180, (0.5, 2.5), (-0.5, 2.5), 0),
        ('acc_pitch4', 'right', 0, (-0.5, 2.5), (0.5, 2.5), 4),
    ]
    for name, face, hd, s, e, pitch in cases:
        if e is None:
            e = (s[0] + math.cos(math.radians(hd)), s[1] + math.sin(math.radians(hd)))
        m0 = robot_marker(s, hd, face, pitch)
        m1 = robot_marker(e, hd, face, 0)
        truth = floor_truth(s, e, hd)
        meta = {'face': face, 'heading': hd, 'start_xy': list(s),
                'end_xy': list(e), 'floor_end': truth, 'pitch_start': pitch}
        save(f'{name}_0', render([m0], bg_room), [m0], meta)
        save(f'{name}_1', render([m1], bg_room), [m1], meta)


def box_markers(robot_xy, heading, box_offset=(0.08, 0.14), on_floor=None):
    """Robot marker on the right face and a 6 cm box marker facing the
    camera; box_offset = (along robot forward, up) from the robot marker."""
    r = robot_marker(robot_xy, heading, 'right')
    f, left, up = robot_axes(heading)
    if on_floor is None:
        p = r.pos_w + f * box_offset[0] + up * box_offset[1]
    else:
        p = np.array([robot_xy[0], robot_xy[1], 0.04]) + f * on_floor
    b = Marker(2, 0.06, p, marker_rot_world(heading, 'right'))
    return r, b


def box_cases():
    for depth in (2.5, 3.0):
        tag = f'{int(depth * 10)}'
        r, b = box_markers((-0.5, depth), 0)
        save(f'box_{tag}_start', render([r, b], bg_room), [r, b])
        r, b = box_markers((0.5, depth), 0)
        save(f'box_{tag}_carried', render([r, b], bg_room), [r, b])
        r, b = box_markers((0.0, depth), 0, box_offset=(0.28, 0.14))
        save(f'box_{tag}_slid', render([r, b], bg_room), [r, b])
        r, b = box_markers((0.5, depth), 0, on_floor=-0.35)
        save(f'box_{tag}_fallen', render([r, b], bg_room), [r, b])


def robustness_cases():
    side = (0.0, 2.5)
    # Blur (defocus / slight motion).
    m = robot_marker(side, 0, 'right')
    save('rb_blur', render([m], bg_room, blur=1.3), [m])
    # Low contrast print in dim light.
    m = robot_marker(side, 0, 'right', black=95, white=150)
    save('rb_low_contrast', render([m], bg_flat(125)), [m])
    # Strong illumination gradient across the frame.
    m = robot_marker((0.1, 2.0), 0, 'right')
    save('rb_gradient', render([m], bg_room, light=lambda w, h: np.tile(
        np.linspace(0.3, 1.1, w, dtype=np.float32), (h, 1))), [m])
    # Shadow edge across the marker (half at 55 % light).
    m = robot_marker((0.0, 2.0), 0, 'right')
    cx = int(m.corners().mean(axis=0)[0])
    save('rb_shadow', render([m], bg_room, light=lambda w, h: np.where(
        np.arange(w)[None, :] < cx + 3, 0.55, 1.0).astype(np.float32).repeat(h, 0)), [m])
    # Strong perspective (marker turned 60 degrees).
    m = robot_marker((0.0, 2.2), 60, 'right')
    save('rb_perspective60', render([m], bg_room), [m])
    # Several markers, rolled in-plane, plus two unknown ids.
    ms = [
        robot_marker((-0.3, 2.4), 0, 'right'),
        Marker(1, 0.10, [0.6, 2.8, 0.12], marker_rot_world(-20, 'right', roll_deg=90)),
        Marker(2, 0.06, [-0.22, 2.4, 0.50], marker_rot_world(0, 'right', roll_deg=180)),
        Marker(7, 0.10, [-0.9, 3.2, 0.6], marker_rot_world(15, 'right', roll_deg=270)),
        Marker(23, 0.10, [0.9, 2.2, 0.45], marker_rot_world(-35, 'right', roll_deg=33)),
    ]
    save('rb_multi', render(ms, bg_room), ms)
    # 45-degree roll, box-size marker at 3 m (cells ~3 px).
    m = Marker(2, 0.06, [0.2, 3.0, 0.5], marker_rot_world(0, 'right', roll_deg=45))
    save('rb_small_roll45', render([m], bg_room, blur=0.6), [m])
    # Occlusions: a hand-like grey bar over one corner of marker 0 and a
    # bar across the data cells of marker 1. Neither may give a wrong id.
    m0 = robot_marker((-0.4, 2.2), 0, 'right')
    m1 = Marker(1, 0.10, [0.4, 2.2, 0.35], marker_rot_world(0, 'right'))
    c0 = m0.corners() * SS
    c1 = m1.corners() * SS

    def occ0(big):
        x, y = c0[1]
        cv2.circle(big, (int(x), int(y)), int(0.35 * np.linalg.norm(c0[1] - c0[0])), 150, -1)

    def occ1(big):
        y = int(c1[:, 1].mean())
        cv2.rectangle(big, (int(c1[:, 0].min()) - 20, y - 18), (int(c1[:, 0].max()) + 20, y + 18), 200, -1)
    save('rb_occluded', render([m0, m1], bg_room, occluders=(occ0, occ1)), [m0, m1],
         {'occluded': [0, 1]})
    # Minimum quiet zone (1 cm on a 10 cm marker = 0.6 cell) on a dark body.
    for depth in (1.5, 2.5):
        m = robot_marker((0.0, depth), 0, 'right', quiet_cells=0.6, body=45, body_cells=3)
        save(f'rb_quiet1cm_dark_{int(depth * 10)}', render([m], bg_room, blur=0.7), [m])


def clutter_case():
    """No DICT_4X4_50 marker: chessboard, black squares, text, a 5x5 and an
    AprilTag marker, dark discs. Any id found is a false positive."""
    def bg(w, h):
        img = bg_room(w, h).astype(np.uint8)
        s = w / 1280
        # Chessboard 8x6, 24 px squares.
        for r in range(6):
            for c in range(8):
                if (r + c) % 2 == 0:
                    x0, y0 = int((300 + c * 24) * s), int((80 + r * 24) * s)
                    cv2.rectangle(img, (x0, y0), (x0 + int(24 * s), y0 + int(24 * s)), 25, -1)
        # Solid squares and a square with white dots.
        for i, sz in enumerate((20, 40, 70)):
            x0, y0 = int((560 + i * 110) * s), int(90 * s)
            cv2.rectangle(img, (x0, y0), (x0 + int(sz * s), y0 + int(sz * s)), 20, -1)
        x0, y0 = int(900 * s), int(80 * s)
        cv2.rectangle(img, (x0, y0), (x0 + int(60 * s), y0 + int(60 * s)), 20, -1)
        for (dx, dy) in ((15, 15), (40, 20), (25, 42)):
            cv2.rectangle(img, (x0 + int(dx * s), y0 + int(dy * s)),
                          (x0 + int((dx + 8) * s), y0 + int((dy + 8) * s)), 230, -1)
        # Text.
        for j, t in enumerate(('ILAC KUTUSU 2', 'CDTP 0 1 2 #', 'ARUCO')):
            cv2.putText(img, t, (int(80 * s), int((420 + j * 60) * s)),
                        cv2.FONT_HERSHEY_SIMPLEX, 1.4 * s, 20, int(3 * s))
        # Dark discs (wheels).
        cv2.circle(img, (int(700 * s), int(500 * s)), int(70 * s), 30, -1)
        cv2.circle(img, (int(880 * s), int(520 * s)), int(35 * s), 30, -1)
        # Other dictionaries.
        for dname, mid, x0, y0, sz in ((cv2.aruco.DICT_5X5_50, 3, 1000, 420, 120),
                                      (cv2.aruco.DICT_APRILTAG_36h11, 5, 1120, 560, 110),
                                      (cv2.aruco.DICT_6X6_50, 0, 980, 580, 90)):
            dd = cv2.aruco.getPredefinedDictionary(dname)
            n = int(sz * s)
            mk = cv2.aruco.generateImageMarker(dd, mid, n).astype(np.float32)
            q = n // 6
            pad = np.full((n + 2 * q, n + 2 * q), 235, np.float32)
            pad[q:q + n, q:q + n] = np.where(mk > 127, 235, 20)
            X0, Y0 = int(x0 * s) - q, int(y0 * s) - q
            hh, ww = pad.shape
            img[Y0:Y0 + hh, X0:X0 + ww] = pad.astype(np.uint8)
        return img.astype(np.float32)
    save('clutter', render([], bg), [])


if __name__ == '__main__':
    accuracy_cases()
    box_cases()
    robustness_cases()
    clutter_case()
