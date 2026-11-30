import '../../core/camera_config.dart';
import '../../core/format.dart';
import '../../core/spec_config.dart';
import '../../domain/task/test_task.dart';

/// Where a criterion comes from (docs/task-criteria.md "Etiketler").
enum CriterionTag {
  /// [Ş] From the specification; decides the result.
  spec('ŞARTNAME'),

  /// [U] Measurement definition; decides the result.
  measurement('UYGULAMA');

  const CriterionTag(this.label);

  final String label;
}

/// One pass criterion as shown on S2b (and later live on S4).
class TaskCriterion {
  const TaskCriterion({
    required this.name,
    required this.threshold,
    required this.source,
    required this.tag,
  });

  final String name;

  /// The threshold, shown large (e.g. "0,80 – 1,20 m").
  final String threshold;

  /// Measurement source and a short explanation.
  final String source;
  final CriterionTag tag;
}

/// Texts for one task, built from [SpecConfig] so S2b never disagrees with
/// the values the app checks (s2b-task-criteria.md "Kural").
class TaskInfo {
  const TaskInfo({
    required this.kind,
    required this.title,
    required this.tabLabel,
    required this.specRef,
    required this.passSummary,
    required this.goal,
    required this.ending,
    required this.criteria,
    required this.timeout,
    required this.info,
    this.notice,
  });

  final TaskKind kind;
  final String title;

  /// Short label for the S2b tabs.
  final String tabLabel;

  /// Module and specification items, e.g. "Modül B · Ö1-2, Ö1-3".
  final String specRef;

  /// One-line measurable pass condition on the S2 task card.
  final String passSummary;
  final String goal;

  /// How the test starts and ends.
  final String ending;

  /// [Ş] and [U] criteria; all must hold to pass. In order (G4: A4 → A5).
  final List<TaskCriterion> criteria;

  /// Timeout rule for this task.
  final String timeout;

  /// [B] values: reported, do not affect the result.
  final String info;

  /// Extra reminder for the operator (G4 target distance).
  final String? notice;
}

String directionLabel(ExpectedDirection d) => switch (d) {
      ExpectedDirection.forward => 'İleri',
      ExpectedDirection.backward => 'Geri',
    };

/// Text of a [StartBlock] shown under "Testi Başlat".
String startBlockText(StartBlock block) => switch (block) {
      StartBlock.notConnected => 'Robot bağlı değil',
      StartBlock.noTask => 'Görev seçin',
      StartBlock.cameraDenied => 'Kamera izni yok',
      StartBlock.cameraNotReady => 'Kamera hazır değil',
      StartBlock.lowStorage => 'Depolama yetersiz: en az '
          '${(CameraConfig.minFreeBytes / 1000000).round()} MB boş alan gerekli',
      StartBlock.calibrationRequired => 'Kalibrasyon gerekli',
      StartBlock.stationRequired => 'Kalibrasyonda istasyon noktası gerekli',
      StartBlock.noDirection => 'Beklenen yönü seçin',
    };

/// Rules shared by all tasks (O1–O4).
List<String> commonRules() => <String>[
      'Robot düşmez: |eğim| ≥ ${formatDegrees(SpecConfig.fallTiltDeg)} '
          'ya da robotun düşme bildirimi "düştü" sayılır.',
      'İlaç kutusu robotta kalır: kutu etiketiyle otomatik; robottan '
          '${formatCentimetres(SpecConfig.boxSeparationM)}\'den fazla '
          'ayrılırsa "düştü" sayılır.',
      'Kayıt mühürlenir: video + JSON + SHA-256.',
      'Ölçüm kesilirse (bağlantı ${formatSeconds(SpecConfig.linkLostAfter)}, '
          'işaretçi ${formatSeconds(SpecConfig.markerLostAfter)} üzeri '
          'kaybolursa) ilgili kriter "ölçülemedi" olur ve sonuç Kaldı.',
    ];

/// Shown after the criteria: values that never change the result.
const String infoOnlyNote = 'Bilgi olarak raporlanır, kararı etkilemez';

/// Describes "the robot stands still" (T1) for the criteria texts.
String _stillText() => '${formatSeconds(SpecConfig.stillWindow)} içinde '
    '≤ ${formatCentimetres(SpecConfig.stillRangeM)} oynama = hareketsiz';

String _range() => '${formatDecimal(SpecConfig.minDistanceM, 2)} – '
    '${formatMetres(SpecConfig.maxDistanceM)}';

String _station() => '≤ ${formatMetres(SpecConfig.stationRadiusM)}';

TaskInfo taskInfo(TaskKind kind) {
  switch (kind) {
    case TaskKind.staticBalance:
      final String hold = formatSeconds(SpecConfig.staticBalanceDuration);
      return TaskInfo(
        kind: kind,
        title: 'Statik Denge',
        tabLabel: 'Denge',
        specRef: 'Modül A · Ö1-1',
        passSummary: '≥ $hold düşmeden dengede',
        goal: 'Robot $hold dengede kalır.',
        ending: '"Testi Başlat" ile ölçüm başlar. Kayıt '
            '${formatSeconds(SpecConfig.staticBalanceRecordFor)}\'de biter; '
            '$hold sonrası yalnız bilgi.',
        criteria: <TaskCriterion>[
          TaskCriterion(
            name: 'Düşmeden geçen süre',
            threshold: '0 – $hold düşme yok',
            source: 'Telemetri (eğim, düşme bildirimi); yedek kamera',
            tag: CriterionTag.spec,
          ),
        ],
        timeout: 'Zaman aşımı yok: kayıt '
            '${formatSeconds(SpecConfig.staticBalanceRecordFor)}\'de biter.',
        info: 'Başlangıçtan en büyük uzaklaşma, en büyük |eğim|, '
            '$hold sonrası durum.',
      );
    case TaskKind.guidance:
      final String stop = formatSeconds(SpecConfig.guidanceStopHold, digits: 1);
      return TaskInfo(
        kind: kind,
        title: 'Robot Yönlendirmesi',
        tabLabel: 'Yönlendirme',
        specRef: 'Modül B · Ö1-2, Ö1-3',
        passSummary: 'Yön doğru · ${_range()} · sonra '
            '≥ ${formatSeconds(SpecConfig.guidanceStopHold)} dur',
        goal: 'Robot seçilen yönde (İleri ya da Geri) ${_range()} gider '
            've durur.',
        ending: 'Mesafe ≥ ${formatMetres(SpecConfig.minDistanceM)} iken robot '
            '$stop hareketsiz kalınca ya da "Testi Bitir" ile biter. '
            'Ara duraklar testi bitirmez.',
        criteria: <TaskCriterion>[
          const TaskCriterion(
            name: 'Hareket yönü',
            threshold: '= beklenen yön',
            source: 'Kamera: yer değiştirmenin robotun ilk ileri yönü '
                'üzerindeki işareti',
            tag: CriterionTag.spec,
          ),
          TaskCriterion(
            name: 'Mesafe',
            threshold: _range(),
            source: 'Kamera: başlangıç ile son konum arası düz uzaklık',
            tag: CriterionTag.spec,
          ),
          TaskCriterion(
            name: 'Son konumda durma',
            threshold: '≥ $stop',
            source: 'Kamera: ${_stillText()}',
            tag: CriterionTag.spec,
          ),
        ],
        timeout: '${formatSeconds(SpecConfig.guidanceTimeout)} içinde '
            'bitmezse Kaldı.',
        info: 'Yanal sapma, dönüş miktarı, ara duraklar, süre, ortalama hız.',
      );
    case TaskKind.charging:
      final String within =
          formatSeconds(SpecConfig.chargeStartWithin, digits: 1);
      return TaskInfo(
        kind: kind,
        title: 'Şarj Etme',
        tabLabel: 'Şarj',
        specRef: 'Modül C · Ö3-3',
        passSummary: 'İstasyona varıştan sonra şarj '
            '≤ ${formatSeconds(SpecConfig.chargeStartWithin)}',
        goal: 'Robot istasyona yerleştikten sonra şarj en geç '
            '${formatSeconds(SpecConfig.chargeStartWithin)} içinde '
            'kendiliğinden başlar.',
        ending: 'Şarj başladıktan sonra robot istasyonda hareketsiz kalınca, '
            'en geç şarjdan ${formatSeconds(SpecConfig.chargeStartWithin)} '
            'sonra ya da "Testi Bitir" ile biter.',
        criteria: <TaskCriterion>[
          TaskCriterion(
            name: 'Robot istasyonda',
            threshold: _station(),
            source: 'Kamera: son durma konumunun İstasyon noktasına uzaklığı',
            tag: CriterionTag.measurement,
          ),
          TaskCriterion(
            name: 'Şarj gecikmesi Δ',
            threshold: '≤ $within',
            source: 'Robotun şarj bildirimi − kameradaki varış anı '
                '(yedek: telemetri)',
            tag: CriterionTag.spec,
          ),
          TaskCriterion(
            name: 'Şarj istasyonda başladı',
            threshold: _station(),
            source: 'Kamera: şarj anında robotun İstasyon noktasına uzaklığı',
            tag: CriterionTag.measurement,
          ),
        ],
        timeout: '${formatSeconds(SpecConfig.chargingTimeout)} içinde şarj '
            'başlamazsa Kaldı.',
        info: 'Yerleşmede eğim, yaklaşma süresi, pil başta ve sonda.',
      );
    case TaskKind.integrated:
      final String wait =
          formatSeconds(SpecConfig.targetWaitDuration, digits: 1);
      final String within =
          formatSeconds(SpecConfig.chargeStartWithin, digits: 1);
      return TaskInfo(
        kind: kind,
        title: 'Bütünleşik Görev',
        tabLabel: 'Bütünleşik',
        specRef: 'Modül E · Ö5',
        passSummary: 'Hedefte ${formatSeconds(SpecConfig.targetWaitDuration)} '
            'bekle · istasyona yerleş · şarj '
            '≤ ${formatSeconds(SpecConfig.chargeStartWithin)}',
        goal: 'Hedefe git → kutuyu düşürmeden '
            '${formatSeconds(SpecConfig.targetWaitDuration)} bekle → '
            'istasyona yerleş → şarj başlar.',
        ending: 'Şarj adımı (A5) tamamlanınca ya da "Testi Bitir" ile biter.',
        criteria: <TaskCriterion>[
          TaskCriterion(
            name: 'A4 Hedefte bekleme',
            threshold: '≥ $wait',
            source: 'Kamera: hareket başladıktan sonra, istasyona '
                '> ${formatMetres(SpecConfig.stationRadiusM)} uzakta '
                'hareketsiz; kutu robotta',
            tag: CriterionTag.spec,
          ),
          TaskCriterion(
            name: 'A5 Şarj',
            threshold: 'Δ ≤ $within',
            source: 'Şarj Etme kuralı: istasyonda ${_station()}, varıştan '
                'sonra şarj',
            tag: CriterionTag.spec,
          ),
        ],
        timeout: '${formatSeconds(SpecConfig.integratedTimeout)} içinde şarj '
            'başlamazsa Kaldı.',
        info: 'A1 başlangıç dengesi, A2 taşıma mesafesi, A3 yön değiştirme, '
            'adım zamanları, toplam süre ve yol.',
        notice: 'Hedef noktayı istasyondan en az '
            '${formatCentimetres(SpecConfig.stationRadiusM)} uzakta seçin.',
      );
  }
}
