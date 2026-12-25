import 'package:radiologist_ai/core/app_strings.dart';

/// General clinical symptom references associated with the model's output labels.
///
/// These are educational associations only. Symptoms are not inferred from an
/// X-ray, and a model label does not establish a clinical diagnosis.
class ClinicalSymptomInfo {
  final String titleAr;
  final String titleEn;
  final List<String> symptomsAr;
  final List<String> symptomsEn;
  final String noteAr;
  final String noteEn;

  const ClinicalSymptomInfo({
    required this.titleAr,
    required this.titleEn,
    this.symptomsAr = const [],
    this.symptomsEn = const [],
    required this.noteAr,
    required this.noteEn,
  });

  String get title => AppStrings.isArabic ? titleAr : titleEn;
  List<String> get symptoms => AppStrings.isArabic ? symptomsAr : symptomsEn;
  String get note => AppStrings.isArabic ? noteAr : noteEn;

  static String _normalize(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
  }

  static ClinicalSymptomInfo forResult({
    required String specialistModelName,
    required String label,
  }) {
    final model = specialistModelName
        .trim()
        .toLowerCase()
        .replaceFirst(RegExp(r'_model$'), '');
    final key = _normalize(label);

    switch (model) {
      case 'brain':
      case 'brian':
        switch (key) {
          case 'brain_tumor':
            return const ClinicalSymptomInfo(
              titleAr: 'أعراض قد ترافق الأورام الدماغية',
              titleEn: 'Symptoms that may accompany brain tumors',
              symptomsAr: [
                'صداع مستمر أو يزداد تدريجياً',
                'نوبات تشنج أو اختلاجات جديدة',
                'غثيان أو قيء متكرر',
                'ضعف أو خدر في أحد جانبي الجسم',
                'اضطراب الرؤية أو الكلام أو التوازن أو الذاكرة',
              ],
              symptomsEn: [
                'Persistent or gradually worsening headaches',
                'New seizures',
                'Repeated nausea or vomiting',
                'Weakness or numbness on one side of the body',
                'Changes in vision, speech, balance, or memory',
              ],
              noteAr: 'تختلف الأعراض حسب موقع الورم ونوعه وحجمه، وقد تنتج الأعراض نفسها عن أسباب أخرى. لا تثبت هذه الفئة وجود ورم.',
              noteEn: 'Symptoms vary with tumor type, size, and location, and may have other causes. This model class does not confirm a tumor.',
            );
          case 'glioma_tumor':
            return const ClinicalSymptomInfo(
              titleAr: 'أعراض محتملة للورم الدبقي',
              titleEn: 'Possible glioma-associated symptoms',
              symptomsAr: [
                'صداع قد يزداد صباحاً أو مع الوقت',
                'نوبات تشنج',
                'غثيان أو قيء',
                'ضعف أو خدر وصعوبة في التوازن أو المشي',
                'تغيرات في الرؤية أو الكلام أو الذاكرة',
              ],
              symptomsEn: [
                'Headaches that may worsen in the morning or over time',
                'Seizures',
                'Nausea or vomiting',
                'Weakness, numbness, or difficulty with balance or walking',
                'Changes in vision, speech, or memory',
              ],
              noteAr: 'قد لا تظهر كل هذه الأعراض، كما أن وجودها لا يحدد نوع الورم. يلزم تقييم طبي وتصوير مناسب للتأكد.',
              noteEn: 'Not all symptoms occur in every person, and symptoms cannot identify tumor type. Medical assessment and appropriate imaging are required.',
            );
          case 'meningioma_tumor':
            return const ClinicalSymptomInfo(
              titleAr: 'أعراض محتملة للورم السحائي',
              titleEn: 'Possible meningioma-associated symptoms',
              symptomsAr: [
                'قد لا تظهر أعراض لسنوات',
                'صداع متزايد أو متغير',
                'نوبات تشنج',
                'تغيرات في الرؤية أو السمع أو الشم',
                'ضعف أو خدر في أحد الأطراف',
              ],
              symptomsEn: [
                'May cause no symptoms for years',
                'Progressive or changing headaches',
                'Seizures',
                'Changes in vision, hearing, or smell',
                'Weakness or numbness in a limb',
              ],
              noteAr: 'كثير من الأورام السحائية بطيئة النمو وقد تكون بلا أعراض؛ تعتمد الأعراض على الموقع والحجم.',
              noteEn: 'Many meningiomas grow slowly and may remain symptom-free; symptoms depend on location and size.',
            );
          case 'pituitary_tumor':
            return const ClinicalSymptomInfo(
              titleAr: 'أعراض محتملة لأورام الغدة النخامية',
              titleEn: 'Possible pituitary-tumor symptoms',
              symptomsAr: [
                'صداع أو نقص في مجال الرؤية الجانبي',
                'اضطراب الدورة الشهرية أو إفراز الحليب دون رضاعة',
                'انخفاض الرغبة الجنسية أو مشكلات الخصوبة',
                'تغير حجم اليدين أو القدمين أو زيادة التعرق في بعض الأنواع',
                'غثيان أو دوخة بحسب الحالة',
              ],
              symptomsEn: [
                'Headache or loss of peripheral vision',
                'Menstrual changes or unexpected breast-milk production',
                'Reduced libido or fertility problems',
                'Enlargement of hands or feet, or increased sweating in some types',
                'Nausea or dizziness in some cases',
              ],
              noteAr: 'تعتمد الأعراض على الهرمون الذي قد يفرزه الورم وعلى حجمه؛ وقد لا تظهر أعراض واضحة.',
              noteEn: 'Symptoms depend on tumor size and whether it produces hormones; some tumors cause few or no obvious symptoms.',
            );
          case 'healthy':
            return _normal(
              titleAr: 'تصنيف دماغ طبيعي',
              titleEn: 'Normal brain-model classification',
            );
        }
        break;

      case 'chest':
        switch (key) {
          case 'covid_19':
            return const ClinicalSymptomInfo(
              titleAr: 'أعراض محتملة لكوفيد-19',
              titleEn: 'Possible COVID-19 symptoms',
              symptomsAr: [
                'حمى أو قشعريرة',
                'سعال أو التهاب الحلق واحتقان الأنف',
                'ضيق التنفس',
                'إرهاق وآلام العضلات أو الصداع',
                'فقدان جديد لحاستي الشم أو التذوق',
              ],
              symptomsEn: [
                'Fever or chills',
                'Cough, sore throat, or nasal congestion',
                'Shortness of breath',
                'Fatigue, muscle aches, or headache',
                'New loss of taste or smell',
              ],
              noteAr: 'الأعراض متفاوتة وقد لا تظهر جميعها. تصنيف صورة الصدر وحده لا يؤكد عدوى كوفيد-19؛ يلزم الاختبار والتقييم السريري.',
              noteEn: 'Symptoms vary and may be absent. A chest-image class alone cannot confirm COVID-19; testing and clinical assessment are needed.',
            );
          case 'emphysema':
            return const ClinicalSymptomInfo(
              titleAr: 'أعراض محتملة لانتفاخ الرئة',
              titleEn: 'Possible emphysema symptoms',
              symptomsAr: [
                'ضيق التنفس، خاصة أثناء النشاط',
                'سعال متكرر وقد يصاحبه بلغم',
                'صفير أثناء التنفس',
                'إحساس بضيق أو ثقل في الصدر',
                'إرهاق',
              ],
              symptomsEn: [
                'Shortness of breath, especially during activity',
                'Frequent cough, sometimes with mucus',
                'Wheezing',
                'Chest tightness or heaviness',
                'Fatigue',
              ],
              noteAr: 'قد تكون الحالة بلا أعراض في بدايتها. يتطلب تأكيد مرض الانسداد الرئوي تقييم وظائف التنفس، وليس صورة الأشعة وحدها.',
              noteEn: 'Early emphysema may cause no symptoms. Confirmation of obstructive lung disease requires respiratory-function assessment, not an X-ray alone.',
            );
          case 'tuberculosis':
            return const ClinicalSymptomInfo(
              titleAr: 'أعراض محتملة للسل الرئوي النشط',
              titleEn: 'Possible active pulmonary tuberculosis symptoms',
              symptomsAr: [
                'سعال يستمر ثلاثة أسابيع أو أكثر',
                'بلغم وقد يكون مصحوباً بالدم',
                'ألم في الصدر',
                'حمى وتعرق ليلي وقشعريرة',
                'نقص الوزن أو الشهية وإرهاق',
              ],
              symptomsEn: [
                'Cough lasting three weeks or longer',
                'Sputum, sometimes with blood',
                'Chest pain',
                'Fever, night sweats, or chills',
                'Weight loss, reduced appetite, or fatigue',
              ],
              noteAr: 'قد لا يسبب السل الكامن أي أعراض. لا تؤكد صورة الصدر وحدها السل النشط؛ يلزم تقييم واختبارات مخصصة.',
              noteEn: 'Latent TB causes no symptoms. A chest image alone does not confirm active TB; clinical assessment and specific tests are required.',
            );
          case 'lung_opacity':
            return const ClinicalSymptomInfo(
              titleAr: 'أعراض تعتمد على سبب العتامة الرئوية',
              titleEn: 'Symptoms depend on the cause of lung opacity',
              symptomsAr: [
                'قد لا تظهر أي أعراض',
                'سعال',
                'حمى إذا كان السبب عدوى',
                'ضيق التنفس',
                'انزعاج أو ألم في الصدر',
              ],
              symptomsEn: [
                'There may be no symptoms',
                'Cough',
                'Fever when infection is the cause',
                'Shortness of breath',
                'Chest discomfort or pain',
              ],
              noteAr: 'العتامة وصف لمظهر في الصورة وليست تشخيصاً لمرض محدد؛ فقد ترتبط بعدوى أو التهاب أو أسباب أخرى، ويحدد الطبيب السبب.',
              noteEn: 'Opacity describes an imaging appearance, not one specific disease. It can have infectious, inflammatory, or other causes that require clinical interpretation.',
            );
          case 'pneumonia':
            return const ClinicalSymptomInfo(
              titleAr: 'أعراض محتملة للالتهاب الرئوي',
              titleEn: 'Possible pneumonia symptoms',
              symptomsAr: [
                'سعال وقد يصاحبه بلغم',
                'حمى وقشعريرة',
                'ضيق التنفس',
                'ألم في الصدر يزداد مع التنفس أو السعال',
                'إرهاق وآلام في الجسم',
              ],
              symptomsEn: [
                'Cough, sometimes with phlegm',
                'Fever and chills',
                'Shortness of breath',
                'Chest pain that worsens with breathing or coughing',
                'Fatigue and body aches',
              ],
              noteAr: 'تختلف الأعراض حسب العمر والسبب وشدة الحالة. يجب تفسير صورة الصدر مع الفحص السريري.',
              noteEn: 'Symptoms vary with age, cause, and severity. The chest image must be interpreted together with clinical assessment.',
            );
          case 'normal':
            return _normal(
              titleAr: 'تصنيف صورة صدر طبيعية',
              titleEn: 'Normal chest-model classification',
            );
        }
        break;

      case 'knee':
        switch (key) {
          case '0normal':
            return _normal(
              titleAr: 'تصنيف ركبة طبيعي',
              titleEn: 'Normal knee-model classification',
            );
          case '1doubtful':
          case '2mild':
          case '3moderate':
          case '4severe':
            return const ClinicalSymptomInfo(
              titleAr: 'أعراض قد ترافق التغيرات التنكسية أو خشونة الركبة',
              titleEn: 'Symptoms that may accompany knee osteoarthritis changes',
              symptomsAr: [
                'ألم في الركبة عند المشي أو صعود الدرج أو تحميل الوزن',
                'تيبّس بعد الراحة أو عند الاستيقاظ',
                'إيلام أو تورم حول المفصل',
                'خشخشة أو إحساس بالاحتكاك أثناء الحركة',
                'نقص مدى الحركة أو صعوبة فرد الركبة',
              ],
              symptomsEn: [
                'Knee pain when walking, climbing stairs, or bearing weight',
                'Stiffness after rest or on waking',
                'Joint tenderness or swelling',
                'Grinding or crackling with movement',
                'Reduced range of motion or difficulty straightening the knee',
              ],
              noteAr: 'هذه درجات تصنيف شعاعي وليست مقياساً مباشراً للألم؛ فقد تكون التغيرات واضحة مع أعراض قليلة أو العكس.',
              noteEn: 'These are radiographic grades, not a direct measure of pain. Imaging changes can be marked with few symptoms, or vice versa.',
            );
          case 'osteopenia':
            return const ClinicalSymptomInfo(
              titleAr: 'ما قد يرتبط بنقص كثافة العظام',
              titleEn: 'What may accompany osteopenia',
              symptomsAr: [
                'غالباً لا توجد أعراض محسوسة',
                'قد يُكتشف عند تقييم كثافة العظام أو بعد حدوث كسر',
              ],
              symptomsEn: [
                'Usually causes no noticeable symptoms',
                'May be found during bone-density assessment or after a fracture',
              ],
              noteAr: 'نقص كثافة العظام لا يسبب عادة ألماً بحد ذاته؛ ولا يمكن استنتاج خطر الكسر أو قياس الكثافة بدقة من هذه الفئة وحدها.',
              noteEn: 'Osteopenia usually does not cause pain by itself. Fracture risk or bone density cannot be accurately established from this model class alone.',
            );
          case 'osteoporosis':
            return const ClinicalSymptomInfo(
              titleAr: 'ما قد يرتبط بهشاشة العظام',
              titleEn: 'What may accompany osteoporosis',
              symptomsAr: [
                'غالباً لا توجد أعراض حتى حدوث كسر',
                'كسر بعد سقوط بسيط أو مجهود محدود',
                'ألم ظهر مفاجئ أو شديد عند حدوث كسر فقري',
                'نقص الطول أو انحناء الظهر مع الكسور الفقرية',
              ],
              symptomsEn: [
                'Usually no symptoms until a fracture occurs',
                'Fracture after a minor fall or limited strain',
                'Sudden or severe back pain with a vertebral fracture',
                'Height loss or a stooped posture with vertebral fractures',
              ],
              noteAr: 'تأكيد هشاشة العظام وقياس كثافة العظم يحتاجان إلى تقييم طبي وفحوص مخصصة مثل قياس كثافة العظام.',
              noteEn: 'Confirming osteoporosis and measuring bone density require clinical assessment and dedicated testing such as bone-density scanning.',
            );
        }
        break;

      case 'hand':
        switch (key) {
          case 'normal':
            return _normal(
              titleAr: 'تصنيف صورة يد طبيعي',
              titleEn: 'Normal hand-model classification',
            );
          case 'mild':
          case 'moderate':
          case 'severe':
            return const ClinicalSymptomInfo(
              titleAr: 'أعراض عامة قد ترافق تغيرات غير طبيعية في اليد',
              titleEn: 'General symptoms that may accompany hand abnormalities',
              symptomsAr: [
                'ألم أو إيلام في اليد أو الأصابع',
                'تيبّس أو تورّم المفاصل',
                'ضعف القبضة أو صعوبة الإمساك بالأشياء',
                'نقص حركة الأصابع أو اليد',
              ],
              symptomsEn: [
                'Pain or tenderness in the hand or fingers',
                'Joint stiffness or swelling',
                'Reduced grip strength or difficulty holding objects',
                'Limited finger or hand movement',
              ],
              noteAr: 'تسميات خفيف/متوسط/شديد لا تحدد وحدها نوع المرض أو سبب التغير؛ لذلك عُرضت أعراض عامة فقط.',
              noteEn: 'Mild/moderate/severe labels alone do not identify the underlying disease or cause, so only general symptoms are listed.',
            );
        }
        break;

      case 'elbow':
      case 'finger':
      case 'forearm':
      case 'humerus':
      case 'shoulder':
      case 'wrist':
        if (key == 'positive') {
          return const ClinicalSymptomInfo(
            titleAr: 'أعراض قد ترافق وجود تغير غير طبيعي في العظام أو المفاصل',
            titleEn: 'Symptoms that may accompany an abnormal musculoskeletal X-ray',
            symptomsAr: [
              'ألم موضعي في المنطقة المصوّرة',
              'إيلام عند اللمس أو الحركة',
              'تورّم أو كدمات',
              'صعوبة أو محدودية في الحركة أو استخدام الطرف',
            ],
            symptomsEn: [
              'Localized pain in the imaged area',
              'Tenderness with touch or movement',
              'Swelling or bruising',
              'Difficulty or limitation when moving or using the limb',
            ],
            noteAr: 'في بيانات MURA تعني positive أن الصورة صُنّفت غير طبيعية، وليس أنها كسر بالضرورة؛ فقد تشمل كسوراً أو تغيرات تنكسية أو أدوات تثبيت أو ملاحظات أخرى.',
            noteEn: 'In the MURA labels, positive means an abnormal radiograph, not necessarily a fracture. Findings may include fractures, degenerative changes, hardware, or other abnormalities.',
          );
        }
        if (key == 'negative') {
          return const ClinicalSymptomInfo(
            titleAr: 'تصنيف صورة عظام طبيعي',
            titleEn: 'Normal musculoskeletal X-ray classification',
            noteAr: 'تعني negative أن الصورة صُنّفت طبيعية في مجموعة البيانات. لا تعني أن الشخص بلا ألم، ولا تستبعد كل الأسباب المحتملة للأعراض.',
            noteEn: 'Negative means the radiograph was classified as normal in the dataset. It does not mean the person has no pain or rule out every possible cause of symptoms.',
          );
        }
        break;

      case 'teeth':
        switch (key) {
          case 'bdc_bdr':
            return const ClinicalSymptomInfo(
              titleAr: 'أعراض محتملة لتهدم تاج السن أو جذره',
              titleEn: 'Possible symptoms of a broken-down crown or root',
              symptomsAr: [
                'ألم في السن أو عند المضغ',
                'حساسية للبارد أو الساخن',
                'جزء مفقود أو متهدم من السن أو تسوس شديد',
                'قد لا تظهر أعراض واضحة في البداية',
              ],
              symptomsEn: [
                'Tooth pain or pain when chewing',
                'Sensitivity to hot or cold',
                'A missing or severely damaged part of the tooth, or extensive decay',
                'There may be no obvious symptoms at first',
              ],
              noteAr: 'BDC/BDR تعني تهدم التاج أو الجذر؛ ويحدد طبيب الأسنان مدى الضرر وخيارات العلاج بالفحص والصور المناسبة.',
              noteEn: 'BDC/BDR refers to a broken-down crown or root. A dentist must assess the extent of damage and treatment options.',
            );
          case 'caries':
            return const ClinicalSymptomInfo(
              titleAr: 'أعراض محتملة لتسوّس الأسنان',
              titleEn: 'Possible tooth-decay symptoms',
              symptomsAr: [
                'قد لا يسبب التسوس المبكر أعراضاً',
                'ألم الأسنان',
                'حساسية عند تناول الساخن أو البارد أو الحلو',
                'بقع بيضاء أو بنية أو سوداء أو تجويف في السن',
              ],
              symptomsEn: [
                'Early decay may cause no symptoms',
                'Toothache',
                'Sensitivity to hot, cold, or sweet foods and drinks',
                'White, brown, or black spots, or a cavity',
              ],
              noteAr: 'لا يمكن تحديد عمق التسوس أو وصوله إلى العصب من اسم الفئة وحده.',
              noteEn: 'The label alone does not establish how deep the decay is or whether the tooth nerve is involved.',
            );
          case 'fractured_teeth':
            return const ClinicalSymptomInfo(
              titleAr: 'أعراض محتملة لكسر أو تشقق السن',
              titleEn: 'Possible symptoms of a fractured or cracked tooth',
              symptomsAr: [
                'ألم عند المضغ أو العض',
                'حساسية للبارد أو الساخن',
                'حافة حادة أو جزء مكسور من السن',
                'قد لا يسبب التشقق الصغير أعراضاً واضحة',
              ],
              symptomsEn: [
                'Pain when chewing or biting',
                'Sensitivity to hot or cold',
                'A sharp edge or a visible broken part',
                'A small crack may cause few or no obvious symptoms',
              ],
              noteAr: 'يحتاج السن المكسور أو المتشقق إلى فحص طبيب الأسنان حتى إن كان الألم بسيطاً.',
              noteEn: 'A chipped, broken, or cracked tooth should be assessed by a dentist even when pain is mild.',
            );
          case 'healthy_teeth':
            return _normal(
              titleAr: 'تصنيف أسنان سليمة',
              titleEn: 'Healthy-teeth classification',
            );
          case 'impacted_teeth':
            return const ClinicalSymptomInfo(
              titleAr: 'أعراض محتملة للأسنان المنطمرة',
              titleEn: 'Possible impacted-tooth symptoms',
              symptomsAr: [
                'قد لا تسبب الأسنان المنطمرة أي أعراض',
                'ألم في الفك أو حول السن',
                'احمرار أو تورّم أو نزف اللثة',
                'رائحة أو طعم غير مستحب وصعوبة فتح الفم',
              ],
              symptomsEn: [
                'Impacted teeth may cause no symptoms',
                'Jaw pain or pain around the tooth',
                'Red, swollen, or bleeding gums',
                'Bad breath or taste, or difficulty opening the mouth',
              ],
              noteAr: 'قد تؤدي بعض الأسنان المنطمرة إلى التهاب حول السن؛ ويحدد طبيب الأسنان الحاجة إلى المتابعة أو العلاج.',
              noteEn: 'Some impacted teeth can lead to inflammation around the tooth; a dentist determines whether monitoring or treatment is needed.',
            );
          case 'infection':
            return const ClinicalSymptomInfo(
              titleAr: 'أعراض محتملة لعدوى الأسنان أو اللثة',
              titleEn: 'Possible dental or gum infection symptoms',
              symptomsAr: [
                'ألم شديد في السن أو اللثة',
                'تورّم أو احمرار في اللثة أو الوجه أو الفك',
                'حساسية للساخن أو البارد أو طعم سيئ في الفم',
                'صعوبة المضغ أو فتح الفم',
                'حمى أو تورّم الغدد اللمفاوية',
              ],
              symptomsEn: [
                'Severe tooth or gum pain',
                'Swelling or redness of the gums, face, or jaw',
                'Hot/cold sensitivity or a bad taste in the mouth',
                'Difficulty chewing or opening the mouth',
                'Fever or swollen lymph nodes',
              ],
              noteAr: 'تورّم الوجه أو صعوبة البلع أو التنفس تستلزم تقييماً إسعافياً عاجلاً.',
              noteEn: 'Facial swelling or difficulty swallowing or breathing requires urgent emergency assessment.',
            );
        }
        break;

      case 'liver':
        switch (key) {
          case 'liver_healthy_case':
            return _normal(
              titleAr: 'تصنيف حالة كبد سليمة',
              titleEn: 'Healthy-liver model classification',
            );
          case 'liver_tumor_case':
            return const ClinicalSymptomInfo(
              titleAr: 'أعراض محتملة قد ترافق بعض أورام الكبد',
              titleEn: 'Possible symptoms associated with some liver tumors',
              symptomsAr: [
                'قد لا تظهر أعراض في المراحل المبكرة',
                'انزعاج أو ألم أعلى البطن من الجهة اليمنى',
                'انتفاخ البطن أو الشعور بالشبع سريعاً',
                'فقدان الشهية أو نقص الوزن والإرهاق',
                'اصفرار الجلد أو العينين (يرقان)',
              ],
              symptomsEn: [
                'There may be no symptoms in early stages',
                'Discomfort or pain in the upper-right abdomen',
                'Abdominal swelling or feeling full quickly',
                'Reduced appetite, unexplained weight loss, or fatigue',
                'Yellowing of the skin or eyes (jaundice)',
              ],
              noteAr: 'كلمة tumor لا تحدد إن كانت الكتلة حميدة أم خبيثة؛ ولا تستنتج هذه الفئة وحدها نوع الورم أو طبيعته.',
              noteEn: 'The word "tumor" does not establish whether a lesion is benign or malignant. This class alone cannot determine tumor type or behavior.',
            );
        }
        break;
    }

    return const ClinicalSymptomInfo(
      titleAr: 'معلومات الأعراض غير متاحة لهذه الفئة',
      titleEn: 'Symptom information is not mapped for this class',
      noteAr: 'لا ينبغي استنتاج أعراض أو تشخيص طبي من تسمية غير موثقة.',
      noteEn: 'Symptoms or a medical diagnosis should not be inferred from an unmapped label.',
    );
  }

  static ClinicalSymptomInfo _normal({
    required String titleAr,
    required String titleEn,
  }) {
    return ClinicalSymptomInfo(
      titleAr: titleAr,
      titleEn: titleEn,
      noteAr: 'هذه الفئة مصنّفة على أنها طبيعية أو سليمة في النموذج؛ لذلك لا ترتبط بأعراض مرضية محددة. استمرار الأعراض يستدعي تقييماً سريرياً حتى مع نتيجة طبيعية.',
      noteEn: 'This class is categorized as normal or healthy by the model, so no disease-specific symptoms are listed. Persistent symptoms still warrant clinical assessment despite a normal result.',
    );
  }
}
