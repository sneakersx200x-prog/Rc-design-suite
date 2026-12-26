import 'app_state.dart';
import 'punching_engine.dart';

// One dictionary, one function. Every visible string that is not an engineering
// symbol goes through tr(); engineering symbols and units stay as they are,
// because f_cu, wL, mm and kN are not words and translating them would be
// wrong, and they are wrapped so a right-to-left layout cannot reorder them.
//
// A missing key returns the English, which is visible in a render rather than
// silently blank.

/// The fy-correction line the layout screen prints beside the deflection table.
/// cl 4-3-1-3-1 (ب) on printed p.4-65 divides the table's L/d values by Eq
/// [4-81] when the steel is not f_y = 420; the engine divides, so the line has
/// to say divided. The map key, the screen and the test all read this one
/// constant, so the sentence cannot drift away from the arithmetic.
const String kWaiverFyCorrectionNote =
    'cl 4-3-1-3-1 (ب), printed p.4-65: the table\'s L/d values are divided by Eq [4-81]. The table is stated for fy = 420 MPa and this project is at {0} MPa, so the L/d ratios are divided by 0.40 + fy/700 = {1}: above 420 the ratio shrinks and the slab is thicker, below 420 it grows and the slab is thinner';

const Map<String, String> _ar = {
  'Reset the view': 'رجّع المنظر',
  // The key's beam line, in two parts: the word, and the sentence under it.
  'you drew it · the Beams screen designs it':
      'إنت رسمتها · شاشة الكمرات هي اللي بتصممها',
  // Two strings the plan screen asked for and the dictionary did not have, so
  // they printed in English on an Arabic screen.
  'the project could not be created: the drawing is still only here':
      'المشروع ما اتعملش: الرسمة لسه هنا بس',
  'More': 'المزيد',
  'Designing the column groups...': 'بنجهّز مجموعات الأعمدة...',
  'Qup from the chain': '\u2068Qup\u2069 من السلسلة',
  'Qup is below the chain': '\u2068Qup\u2069 أقل من السلسلة',
  'Bar lengths carry the anchorage of cl. 4-2-5-3-a (p.4-54): Ld + 0.30 d at each end that terminates, with Ld from eqs [4-66] and [4-67] (p.4-50, p.4-51) and the As(required)/As(provided) reduction of p.4-51 item z. No lap is added: this beam is carried in one length, and a lap in a member in axial tension is not offered at all, because p.4-58 item e forbids it.': 'أطوال الأسياخ بتحمل تماسك البند ٤-٢-٥-٣-أ (ص.٤-٥٤): Ld + ٠٫٣٠d عند كل طرف بيتوقف، وLd من المعادلتين [٤-٦٦] و[٤-٦٧] (ص.٤-٥٠، ص.٤-٥١) مع تخفيض نسبة As المطلوبة إلى As المقدمة في ص.٤-٥١ بند ز. مفيش تراكب مضاف: الكمرة دي متحمّلة في طول واحد، والتراكب في عنصر معرض لشد محوري مش مطروح خالص، لأن ص.٤-٥٨ بند هـ بيمنعه.',
  'Table (8-2-b) p.119 prints more than one zone for this governorate, and the choice inside it is the site\'s. The calculation here is on the a_g typed from the map (figure 8-1 p.118).': 'الجدول (8-2-b) ص.119 بيطبع أكتر من منطقة للمحافظة دي، والاختيار جواها للموقع نفسه. والحساب هنا على a_g المكتوبة من الخريطة (شكل 8-1 ص.118).',
  'The a_g typed in governs, and table (8-2-a) p.116 prints a different value for this governorate. Both are shown because the difference is the engineer\'s decision: the typed number is the site reading, the table is the governorate value.': 'a_g المكتوبة هي اللي بتحكم، والجدول (8-2-a) ص.116 بيطبع قيمة تانية للمحافظة دي. والاتنين معروضين لأن الفرق قرار المهندس: الرقم المكتوب قراءة الموقع، والجدول قيمة المحافظة.',
  'The a_g typed matches table (8-2-a) p.116 for this governorate.':
      'a_g المكتوبة مطابقة لجدول (8-2-a) ص.116 للمحافظة دي.',
  'table (7-1) p.7-86 prints no row for {0}, so the app has no speed for it: set the speed yourself by picking the printed site it is nearest to (clause 7-4-2), and the row will say it was your reading': 'جدول (7-1) ص.7-86 مافيهوش سطر ل{0}، فالتطبيق ماعندوش سرعة ليها: حدد السرعة بنفسك باختيار الموقع المطبوع اللي المكان أقرب له (بند 7-4-2)، والسطر هيقول إنها قراءتك',
  'The design temperature range, concrete': 'مدى حرارة التصميم للخرسانة',
  'A range you enter instead': 'مدى تكتبه بدله',
  'The page prints one range for the whole country and carries no map and no governorate, so this number is the same in every place: the governorate does not move it. Steel and composite structures take ±{0} K on the same item, and a concrete column ±{1} K between opposite faces.': 'الصفحة بتطبع مدى واحد للبلد كله ومفيهاش خريطة ولا محافظة، فالرقم ده واحد في كل مكان: المحافظة مابتحركهوش. المنشآت المعدنية والمركبة بتاخد ±{0} K في نفس البند، والعمود الخرساني ±{1} K بين الوشين المتقابلين.',
  'clause 5-10 p.53 prints ±{0} K for concrete. The number you typed stands in its place on every page that reads this project.': 'بند 5-10 ص.53 بيطبع ±{0} K للخرسانة. الرقم اللي كتبته هو اللي بيتقرا في كل شاشة بتقرا المشروع.',
  'C_t, the topography coefficient': 'C_t، معامل الطبوغرافيا',
  'Exposure, table (7-3) p.7-88': 'التعرض، جدول (7-3) ص.7-88',
  'Governorate': 'المحافظة',
  'NOT ENTERED YET': 'لسه مدخلتش',
  'Pick a governorate and the tables answer': 'اختار محافظة والجداول تجاوب',
  'Pick the printed site the site is nearest to':
      'اختار الموقع المطبوع اللي المكان أقرب له',
  'READ FROM THE TABLES': 'مقروء من الجداول',
  'THE PLACE': 'الموقع',
  'Tables (7-2) and (7-3) key the topography and the exposure by the ground around the site, not by the governorate: one governorate holds a city centre and open desert both. So they are chosen here, beside the place, and the screen does not read them from its name.': 'جدول (7-2) وجدول (7-3) بيحددوا الطبوغرافيا والتعرض باللي حوالين الموقع، مش باسم المحافظة: المحافظة الواحدة فيها وسط مدينة وصحرا مفتوحة. عشان كده بيتختاروا هنا جنب المنطقة، والشاشة مابتقراهمش من اسمها.',
  'The basic wind speed': 'سرعة الرياح الأساسية',
  'The copies this app has read print no design temperature range against a governorate, so the screen does not fill one: a number filled here would be a number no page says. What is entered is used as the design range, and the row says it is entered.': 'النسخ اللي التطبيق قراها ماطبعتش مدى حرارة تصميم مقابل محافظة، فالشاشة مابتعبيش رقم: أي رقم يتحط هنا يبقى رقم مفيش صفحة بتقوله. اللي تكتبه هو اللي بيدخل كمدى تصميم، والسطر بيقول إنه مكتوب.',
  'The design temperature range': 'مدى حرارة التصميم',
  'The governorates, table (8-2-b) p.119': 'المحافظات، جدول (8-2-b) ص.119',
  'The height k is read at': 'الارتفاع اللي k بيتقرا عنده',
  'The place': 'الموقع',
  'The seismic zone': 'المنطقة الزلزالية',
  'The table names no row for this governorate, so the app prints no zone. Figure (8-1) p.118 is the map that covers a place the table misses, and it is not digitised here.': 'الجدول ماطبعش سطر للمحافظة دي، فالتطبيق مابيطبعش منطقة. شكل (8-1) ص.118 هو الخريطة اللي بتغطي مكان الجدول سايبه، ومش مرقمة هنا.',
  'Topography, table (7-2) p.7-87': 'الطبوغرافيا، جدول (7-2) ص.7-87',
  'V you enter instead': 'V اللي تكتبه بدله',
  'What the design uses': 'اللي التصميم بيمشي عليه',
  'Which row of {0}': 'أنهي سطر في {0}',
  'Which site in {0}': 'أنهي موقع في {0}',
  'a_g you enter instead': 'a_g اللي تكتبه بدله',
  'a_g, the design ground acceleration': 'a_g، عجلة الأرض التصميمية',
  'clause 7-4-2: a location the table does not list takes the value of the nearest site it does list. Which site is nearest is a fact about the map, and this app does not carry one, so it does not choose for you: pick the printed site the site is nearest to, and the row will say it was your reading.': 'بند 7-4-2: المكان اللي الجدول ماذكرهوش بياخد قيمة أقرب موقع مذكور. وأقرب موقع ده حقيقة في الخريطة، والتطبيق مامعاهوش خريطة، فمابيختارش عنك: اختار الموقع المطبوع اللي المكان أقرب له، والسطر هيقول إنه قراءتك.',
  'k, the exposure coefficient': 'k، معامل التعرض',
  'manual, not from the code': 'مكتوب بإيدك، مش من الكود',
  'no row for {0}': 'مفيش سطر ل{0}',
  'no row in table (7-1)': 'مفيش سطر في جدول (7-1)',
  'outside the table': 'برا الجدول',
  'pick a governorate first': 'اختار محافظة الأول',
  'table (7-1) prints {0} m/s for {1}. The number you typed stands in its place on every page that reads this project, and this line is on the report so the difference is not silent.': 'جدول (7-1) بيطبع {0} م/ث ل{1}. الرقم اللي كتبته هو اللي بيتقرا في كل شاشة بتقرا المشروع، والسطر ده في التقرير عشان الفرق مايبقاش ساكت.',
  'table (7-3) stops at {0} m': 'جدول (7-3) بيقف عند {0} م',
  'table (8-2-a) prints {0} g for zone {1}. The number you typed stands in its place on every page that reads this project.': 'جدول (8-2-a) بيطبع {0} g للمنطقة {1}. الرقم اللي كتبته هو اللي بيتقرا في كل شاشة بتقرا المشروع.',
  'table (8-2-b) p.119 prints the governorates':
      'جدول (8-2-b) ص.119 بيطبع المحافظات',
  'table (8-2-b) prints {0} rows for this governorate, so the zone depends on the site inside it': 'جدول (8-2-b) بيطبع {0} سطور للمحافظة دي، فالمنطقة بتتوقف على الموقع جواها',
  'the table prints {0} for this row and leaves the choice inside the governorate to the site; the governing one - the higher - is taken, which is what clause 8-4-1-4 asks for': 'الجدول بيطبع {0} للسطر ده وبيسيب الاختيار جوه المحافظة للموقع؛ وبيتاخد الحاكم — الأعلى — وده اللي بند 8-4-1-4 بيطلبه',
  'this governorate holds {0} printed rows, so the table does not say which one is the site':
      'المحافظة دي فيها {0} سطر مطبوع، فالجدول مابيقولش أنهي واحد الموقع',
  'It does not compute a wind pressure. The wind page reads the site from this record and does the chapter-7 arithmetic on its own page.': 'مابيحسبش ضغط رياح. شاشة الرياح بتقرا الموقع من السجل ده وتعمل حساب الباب السابع في صفحتها.',
  'It does not design for the earthquake. The seismic page reads the place from this record and designs; the zone and a_g here are the table rows it starts from.': 'مابيصممش للزلزال. شاشة الزلازل بتقرا المنطقة من السجل ده وتصمم؛ والمنطقة وa_g هنا هما سطور الجدول اللي بتبدأ منها.',
  'It does not interpolate a governorate the tables do not print, and it does not read the seismic map (figure 8-1) that covers them.': 'مابيعملش استيفاء لمحافظة الجداول ماطبعتهاش، ومابيقراش خريطة الزلازل (شكل 8-1) اللي بتغطيها.',
  'Table (8-2-b) p.119 prints more than one zone for this governorate, and the engine takes the governing (higher) of the named zones, which is what clause 8-4-1-4 p.117 asks: design on the maximum design ground acceleration. If the site is in the lower zone, type its a_g from the map and it governs.': 'الجدول (8-2-ب) ص.119 بيطبع أكتر من منطقة للمحافظة دي، والمحرك بياخد الحاكم — الأعلى — من المناطق المذكورة، وده اللي بيطلبه البند 8-4-1-4 ص.117 (التصميم على القيمة القصوى للعجلة الأرضية التصميمية). ولو الموقع في المنطقة الأقل، اكتب a_g بتاعته من الخريطة وهي اللي تحكم.',
  'NOT READ YET': 'لسه ما اتقريتش',
  'NAMED, WITH ITS PAGE': 'بالاسم وبصفحته',
  'CHECKS AND TESTS': 'الاختبارات والتحقق',
  'VERIFICATION': 'التحقق',
  'WHAT THE ENGINE CHECKED': 'اللي المحرك فحصه',
  'SITE TESTS': 'اختبارات الموقع',
  'OPEN, TAP TO CLOSE': 'مفتوح، اضغط للقفل',
  '{0} TESTS, TAP TO OPEN': '{0} اختبار، اضغط للفتح',
  'WHAT THE CODE REQUIRES': 'اللي الكود بيطلبه',
  'VALUE': 'القيمة',
  'LIMIT': 'الحد',
  'Joint {0}: {1} kN in tension': 'العقدة {0}: {1} kN شد',
  'Support {0}: {1} kNm': 'الركيزة {0}: {1} kNm',
  'Restore the symmetric beam': 'رجع الكمرة المتماثلة',
  '{0} tools. Every other screen in the app keeps the way in it already had from the home page.': '{0} أدوات. وأي شاشة تانية في التطبيق سايبالها طريقها اللي كان ليها من الرئيسية.',
  'direct stiffness': 'الصلابة المباشرة',
  'Joints and members, loads on both, N, Q, M and a member line':
      'عقد وأعضاء وأحمال على الاتنين، وN وQ وM وخط تأثير لعضو',
  'Frame': 'إطار',
  'Direct stiffness on the plane frame: the reactions and N, Q and M are arithmetic, checked against closed solutions and equilibrium in the automated test. No clause of the code decides them.': 'حل الإطار بالصلابة المباشرة: ردود الأفعال وN وQ وM حسابية، متحققة مقابل حلول مغلقة والتوازن في التست الآلي. ولا بند من الكود بيحددها.',
  'Simple beam - {0} m, {1} supports': 'كمرة بسيطة — {0} م، {1} ركيزة',
  'Continuous beam - {0} spans x {1} m, {2} supports':
      'كمرة مستمرة — {0} بحور × {1} م، {2} ركيزة',
  'Frame - draw joints and members': 'إطار — ارسم عقد وأعضاء',
  '{0} joints · {1} members': '{0} عقدة · {1} عضو',
  'Tap the empty space to add a joint, tap a joint and then another to make a member, drag a joint to move it, tap a member to select it.': 'دوس في الفراغ تضيف عقدة، دوس على عقدة وبعدين على عقدة تانية تعمل عضو، اسحب عقدة تحركها، دوس على عضو تختاره.',
  'Frame example': 'مثال إطار',
  'Delete the member': 'امسح العضو',
  'Delete the joint': 'امسح العقدة',
  'The frame is not stable.': 'الإطار مش مستقر.',
  'Equilibrium of the frame: {0} kN': 'اتزان الإطار: {0} kN',
  'Joint {0}': 'العقدة {0}',
  'no support': 'بدون ركيزة',
  'Load {0} kN': 'حمل {0} kN',
  'Member {0}-{1}': 'العضو {0}-{1}',
  'Member length': 'طول العضو',
  'Angle': 'الزاوية',
  'Type the number or drag the joint - the two keep each other right.':
      'اكتب الرقم أو اسحب العقدة — الاتنين بيحدثوا بعض.',
  'Width b': 'عرض b',
  'Depth h': 'عمق h',
  'The change goes into the analysis itself: A = {0} m² and I = {1} m⁴.':
      'التغيير يدخل التحليل نفسه: A = {0} m² و I = {1} m⁴.',
  'no load': 'مفيش حمل',
  'distributed -10': 'موزع −10',
  'distributed -20': 'موزع −20',
  'point -20': 'مركز −20',
  'Tap the member where you want the support':
      'دوس على العضو في المكان اللي عايز الركيزة فيه',
  'Add a support at a point': 'ضيف ركيزة عند نقطة',
  'Member {0}-{1} - N, Q and M': 'العضو {0}-{1} — N و Q و M',
  'Influence line - a unit load travelling member {0}-{1}':
      'خط تأثير — حمل وحدة بيتحرك على العضو {0}-{1}',
  'Section at': 'المقطع عند',
  'Trolley position': 'موضع العربة',
  'Value at this position: {0} kNm': 'القيمة عند الموضع ده: {0} kNm',
  'Support {0} = {1} kN in tension': 'الركيزة {0} = {1} kN شد',
  'Support {0} is fixed and takes {1} kN in tension':
      'الركيزة {0} مثبتة وبتتحمل شد {1} kN',
  'Frames resisting sideways': 'عدد الإطارات المقاومة في الاتجاه ده',
  'Not checked against seismic actions: no seismic case reaches this calculation. This design carries gravity and the other loads alone; carry the seismic case in yourself until the two are joined.': 'مش متحقق من أحمال الزلازل: مفيش حالة زلزالية وصلت للحساب ده. التصميم ده شايل الجاذبية وباقي الأحمال لوحدها؛ احسب حالة الزلازل بنفسك لحد ما الاتنين يتوصلوا.',
  'Seismic case: {0} kN horizontal at the beam, base shear {1} kN, column utilisation {2}. The whole storey force is on this frame - change the frame count if more than one frame resists this direction.': 'حالة زلازل: {0} kN أفقي على الكمرة، دفع القاعدة {1} kN، إجهاد العمود {2}. القوة كلها على الإطار ده — عدّل عدد الإطارات لو فيه أكتر من واحد مقاوم في الاتجاه ده.',
  'Seismic case: {3} kN on the building, of which {0} kN on this frame (frames resisting sideways: {4}); base shear {1} kN, column utilisation {2}.': 'حالة زلازل: {3} kN على المبنى، منها {0} kN للإطار ده (عدد الإطارات المقاومة: {4})؛ دفع القاعدة {1} kN، إجهاد العمود {2}.',
  'M - bending moment (kNm)': 'M — عزم الانحناء (kNm)',
  'Q - shear force (kN)': 'Q — قوة القص (kN)',
  'Influence lines - a unit load travelling the span':
      'خطوط التأثير — حمل وحدة بيتحرك على البحر',
  'Reactions (R)': 'ردود الأفعال (R)',
  'Free truss - joints and members': 'جمالون حر — العقد والأعضاء',
  'Unit load path (the influence line)': 'مسار حمل الوحدة (خط التأثير)',
  'Pick a member - its influence line': 'اختر العضو — خط تأثير العضو',
  'Supports - largest and smallest reaction, with the case':
      'الركائز — أقصى وأقل رد فعل مع الحالة',
  'Reactions - the closed solution beside the engine':
      'ردود الأفعال — الحل المغلق جنب المحرك',
  'Load cases and the envelope': 'حالات التحميل والمغلف',
  'Uplift at a support - the truss will lift':
      'شد عند الركيزة — الجمالون هيرتفع',
  'A pinned or roller support does not hold tension. The end needs a hold-down or a weight.':
      'الركيزة المفصلية والبعجل مش بتمسك شد. لازم تثبيت أو وزن.',
  'Uplift at a support - the beam will lift': 'شد عند الركيزة — الكمرة هترتفع',
  'Pinned and roller supports carry compression only, not tension. The end needs a hold-down or a weight, or make the support fixed.': 'المفصلية والبعجل بيشيلوا ضغط بس، مش شد. لازم تثبيت (hold-down) أو وزن يمسك الطرف، أو خلي الركيزة مثبتة.',
  'Negative moment over an internal support - the top fibre is in tension':
      'عزم سالب فوق ركيزة داخلية — القمة بتاخد شد',
  'The beam is continuous over the support, so the moment is negative and the top surface is in tension. Top steel over the support, wide enough, is what carries it - and this number is for that design, not a positive moment.': 'الكمرة مستمرة فوق الركيزة، فالعزم سالب والسطح العلوي بيتشد. لازم سليح علوي فوق الركيزة بعرض كاف — والرقم ده للتصميم، مش عزم موجب.',
  'Internal force actions and influence lines':
      'أفعال القوى الداخلية وخطوط التأثير',
  'Internal force actions / influence lines':
      'أفعال القوى الداخلية / خطوط التأثير',
  'Influence lines / beams · trusses · frames':
      'خطوط التأثير / كمرات · جمالونات · إطارات',
  'simple beam': 'كمرة بسيطة',
  'cantilever': 'كابولي',
  'two spans, one internal support': 'بحرين بركيزة داخلية',
  'three spans': '3 بحور',
  'four spans': '4 بحور',
  'fixed at both ends': 'مثبتة من الطرفين',
  'Support type': 'نوع الركيزة',
  'Load type': 'نوع الحمل',
  'Distributed shape': 'شكل الموزع',
  'uniform': 'منتظم',
  'triangular': 'مثلث',
  'trapezoidal': 'شبه منحرف',
  'Reading section': 'مقطع القراءة',
  'Number of panels': 'عدد البحور',
  'No numbers': 'مفيش أرقام',
  'Clear the selection': 'إلغاء التحديد',
  'Clear the added loads': 'امسح الأحمال المضافة',
  'selected': 'محدد',
  'joint': 'عقدة',
  'member': 'عضو',
  'beams': 'كمرات',
  'trusses': 'جمالونات',
  'frame': 'إطار',
  'building frame': 'إطار مبنى',
  'hall frame': 'إطار قاعة',
  'pin joint': 'عقدة المفصل',
  'roller joint': 'عقدة الرولر',
  'from joint': 'من عقدة',
  'to joint': 'إلى عقدة',
  'Slab length': 'طول البلاطة',
  'Truss height': 'ارتفاع الجمالون',
  'Load value P': 'قيمة الحمل P',
  'Number of axles': 'عدد المحاور',
  'Axle spacing': 'المسافة بين المحاور',
  'Axle load': 'حمل المحور',
  'Largest positive moment': 'أقصى عزم موجب',
  'Largest negative moment': 'أقصى عزم سالب',
  'Load length': 'طول الحمل',
  'Intensity at the other end': 'الشدة عند الطرف التاني',
  'Load position': 'مكان الحمل',
  'Position of the selected load': 'مكان الحمل المحدد',
  'dead': 'دائم',
  'Largest positive M': 'أقصى M موجب',
  'Largest negative M': 'أقصى M سالب',
  'Member': 'العضو',
  'Largest tension': 'أقصى شد',
  'Largest compression': 'أقصى ضغط',
  'Closed solution for a simple beam': 'حل مغلق لكمرة بسيطة',
  'Trolley': 'العربة',
  'Span length': 'طول البحر',
  'Moment value M': 'قيمة العزم M',
  'Load intensity w': 'شدة الحمل w',
  'Trolley length': 'طول العربية',
  'pinned': 'مفصلية',
  'on rollers': 'بعجل',
  'fixed': 'مثبتة',
  'free support': 'مسند حر',
  'No layer at the founding level': 'مفيش طبقة عند منسوب التأسيس',
  'You chose {0} instead of the soil\'s recommendation ({1}) - say why, because this is what is read later.':
      'اخترت {0} بدل توصية التربة ({1}) — اكتب ليه، لأن ده اللي هيتقرا بعدين.',
  'the depth': 'العمق',
  'Allowable bearing pressure from the report': 'قدرة التحمل المسموحة',
  'Pile base': 'قاعدة الخازوق',
  'Down from the footing\'s level': 'من منسوب القاعدة لأسفل',
  'From your design - the type\'s practical range is written above':
      'من تصميمك — المدى العملي للنوع مكتوب فوق',
  'Optional: it governs the footing\'s share of the load':
      'اختياري: بيحكم نصيب القاعدة من الحمل',
  'The recommendation\'s basis': 'أساس التوصية',
  '+ Borehole': '+ جسة',
  '+ Layer': '+ طبقة',
  'A practice check: a unit base above {0} is marked review - no clause sets the ceiling, so the number is not capped.': 'فحص ممارسة: ارتكاز الوحدة فوق {0} بيتعلم مراجعة — ومفيش بند بيحدد السقف، فالرقم مش بيتسقف.',
  'A practice estimate, not an approved design: the count and the length are computed with the same capacity equations above, and the Egyptian code 203 has no pile clause.': 'تقدير ممارسة — مش تصميم معتمد: العدد والطول بيتحسبوا بنفس معادلات القدرة اللي فوق، والكود المصري 203 مالوش بند خوازيق.',
  'A sanity check': 'فحص معقولية',
  'Allowable': 'المسموح',
  'Area A': 'المساحة A',
  'Boreholes': 'الجسات',
  'Clear the sample': 'امسح العيّنة',
  'Column count': 'عدد الأعمدة',
  'Coordinate x (m)': 'إحداثي x (م)',
  'Coordinate y (m)': 'إحداثي y (م)',
  'Design pressure': 'ضغط التصميم',
  'Engineering origin: 2.5 by default': 'أصل هندسي: 2.5 افتراضي',
  'Engineering origin: 30 by default': 'أصل هندسي: 30 افتراضي',
  'Engineering origin: {0} for the type': 'أصل هندسي: {0} للنوع',
  'Engineering origin: {0} for the type, replaced by the report\'s value':
      'أصل هندسي: {0} للنوع، وتستبدل بقيمة التقرير',
  'Factor of safety': 'معامل الأمان',
  'Footprint (m2)': 'مسقط المنشأ (م²)',
  'Founding depth (m)': 'عمق التأسيس (م)',
  'From': 'من',
  'From the building analysis - zero means the count is not computed':
      'من تحليل المبنى — صفر يعني العدد مش محسوب',
  'From the load to the count and the length': 'من الحمل للعدد والطول',
  'From the soil report': 'من تقرير الجسات',
  'From the soil report - the borehole on the plan':
      'من تقرير الجسات — موقع الجسة على المسقط',
  'From the soil report - the levels below are measured from it':
      'من تقرير الجسات — المناسيب تحت محسوبة منه',
  'From the soil report or a load test - not computed here':
      'من تقرير الجسات أو اختبار تحميل — مش محسوبة هنا',
  'Geotech and foundations': 'الجسات والأساسات',
  'Ground level (m)': 'منسوب سطح الأرض (م)',
  'Groundwater level (m)': 'منسوب المياه الجوفية (م)',
  'K (sand) - zero means the type factor': 'K (رمل) — صفر يعني معامل النوع',
  'Kept with the project': 'محفوظ مع المشروع',
  'Layer level (m)': 'منسوب الطبقة (م)',
  'Layer level: the ground level is not entered':
      'منسوب الطبقة: سطح الأرض مش مدخل',
  'Nearest span between two columns (m)': 'أقرب بحر بين عمودين (م)',
  'No boreholes - add yours': 'مفيش جسات — ضيف جستك',
  'No boreholes - no recommendation': 'مفيش جسات — مفيش توصية',
  'No pile data is saved for this project. The diameter and the length below are defaults (600 mm / 15 m) - not from your design, and the moment you change them they are saved with the geotech.': 'مفيش بيانات خوازيق محفوظة للمشروع ده. القطر والطول اللي تحت افتراضيين (600 مم / 15 م) — مش من تصميمك، وأول ما تعدلهم بيتحفظوا مع الجسات.',
  'No recommendation': 'مفيش توصية',
  'No recommendation and no pile capacity without a borehole: add one and write its layers from the soil report, and only then does the design start.': 'مفيش توصية ولا قدرة خازوق من غير جسة: ضيف جسة واكتب طبقاتها من تقرير الجسات، وساعتها بس يبدأ التصميم.',
  'Not entered - the levels will not be computed, and the depth alone is what is shown':
      'مش مدخل — المناسيب مش هتتحسب، والعمق لوحده هو اللي بيتعرض',
  'Not entered - the recommendation waits on it':
      'مش مدخل — التوصية متوقفة عليه',
  'Nq for the base in sand': 'Nq للارتكاز في الرمل',
  'Optional: it governs the combined footings':
      'اختياري: بيحكم القواعد المشتركة',
  'Optional: the area fraction is computed from it':
      'اختياري: بيه بنحسب نسبة المساحة',
  'Perimeter': 'المحيط',
  'Pile diameter (mm)': 'قطر الخازوق (مم)',
  'Pile length (m)': 'طول الخازوق (م)',
  'Piles': 'الخوازيق',
  'Required area': 'المساحة المطلوبة',
  'Sample': 'عيّنة',
  'Sample - no recommendation': 'عيّنة — مفيش توصية',
  'Skin': 'الاحتكاك',
  'The founding level is not entered': 'منسوب التأسيس مش مدخل',
  'The layers are still the sample - edit a layer or add your borehole':
      'الطبقات لسه عيّنة — عدل بيانات طبقة أو ضيف جستك',
  'The layers the capacity is computed on are the layers of borehole {0} (the same layers above, with their levels and SPT), at the size you change below.': 'الطبقات اللي القدرة محسوبة عليها هي طبقات جسة {0} (نفس الطبقات فوق، بمناسيبها وSPT)، ومقاسها اللي بتعدله تحت.',
  'The pile capacity is computed from stated engineering origins, not from an Egyptian code clause - review it against the soil report.': 'قدرة الخازوق محسوبة بأصول هندسية معلنة، مش ببند كود مصري — راجعها مع تقرير الجسات.',
  'The pile tip is inside no layer': 'قاعدة الخازوق مش جوه أي طبقة',
  'The reason for the disagreement': 'سبب الخلاف',
  'The recommendation': 'التوصية',
  'The skin down the layers': 'توزيع الاحتكاك على الطبقات',
  'The sum of the column loads - optional': 'مجموع أحمال الأعمدة — اختياري',
  'The tip is in': 'القاعدة جوه',
  'There are no boreholes on this project - add one and write its layers from the soil report. Until they are in, there is no recommendation and no design.': 'مفيش جسات على المشروع — ضيف جسة واكتب طبقاتها من تقرير الجسات. لحد ما تدخلها مفيش توصية ولا تصميم.',
  'This capacity is short: a sand layer has no phi, so its skin was counted as zero. Enter phi from the report - the number is not ready to be relied on.': 'القدرة دي ناقصة: فيه طبقة رملية بلا φ، فاحتكاكها اتحسب صفر. إدخل φ من التقرير — الرقم مش جاهز للاعتماد.',
  'To': 'إلى',
  'Total load on the piles': 'الحمل الكلي على الخوازيق',
  'Total service load': 'الحمل الكلي للخدمة',
  'Ultimate': 'الأقصى',
  'Unit base': 'ارتكاز الوحدة',
  'Who gave q_all': 'مين اللي أعطى q_all',
  'Your choice, and above the water level': 'من اختيارك، وفوق منسوب المياه',
  'alpha (clay) - zero means the type factor':
      'α (طفلة) — صفر يعني معامل النوع',
  'assumed - not from a report': 'افتراض — مش من تقرير',
  'entered by the engineer': 'مدخلة بإيد المهندس',
  'from': 'من',
  'from the soil report': 'من تقرير الجسات',
  'm2': 'م²',
  'no layer at the tip': 'مفيش طبقة عند القاعدة',
  'of the footprint': 'من المسقط',
  'recommended': 'موصى به',
  'the longest in the borehole': 'أقصى طول في الجسة',
  'thickness': 'سمك',
  'to': 'إلى',
  'Allowable bearing pressure': 'قدرة التحمل المسموحة',
  'Footings screen': 'شاشة القواعد',
  'Combined footing haunch thickness': 'سمك شطفة القاعدة المشتركة',
  'Footings screen, beside the single footing haunch':
      'شاشة القواعد، جنب شطفة القاعدة المنفصلة',
  'Concrete and steel grades': 'رتبة الخرسانة والحديد',
  'Concrete mix screen': 'شاشة الخلطة',
  'Concrete grade f_cu': 'رتبة الخرسانة fcu',
  'Steel grade f_y': 'رتبة الحديد fy',
  'Slab screen': 'شاشة البلاطة',
  'resultant inside the middle third': 'المحصلة داخل الثلث الأوسط',
  'resultant outside the middle third': 'المحصلة خارج الثلث الأوسط',
  'The footing to scale': 'القاعدة بمقياس رسم',
  'Haunch mm, combined': 'سمك الشطفة، قاعدة مشتركة',
  'No combined footing is designed: {0} missing.':
      'مفيش قاعدة مشتركة متصممة: ناقص {0}.',
  'A footing sized on an assumed pressure is an assumption a man builds from, so nothing is drawn until these are entered.': 'قاعدة متصممة على ضغط مفترض هي افتراض بيتبني عليه، فمفيش رسمة قبل ما الأرقام دي تتكتب.',
  'THE HOOPS IN THE JOINT': 'الكانات في الوصلة',
  'THE JOINT AND ITS STEEL': 'الوصلة وحديدها',
  'A section through the joint at one scale: the column\'s bars running on into the beam, the beam\'s top bars crossing it, the hoops the clause puts inside it, and the cover every one of them is held at. The lengths on it are the engine\'s.': 'مقطع في الوصلة بمقياس واحد: سيخ العمود مكمّل جوه الكمرة، وحديد الكمرة العلوي عابر الوصلة، والكانات اللي البند بيحطها جواها، والغطاء اللي كل واحد فيهم متثبت بيه. والأطوال اللي عليها أرقام المحرك.',
  'a face': 'في الوش',
  'The column bar is anchored straight through the joint: L_d {0} mm against {1} mm offered.':
      'سيخ العمود متمكّن مستقيم في الوصلة: Ld {0} مم مقابل {1} مم متاحة.',
  'The column bar is not anchored straight: L_d {0} mm against {1} mm offered, so it is short by {2} mm. What would work: a column {3} mm deep, or a bar no larger than {4} mm, or a hook.': 'سيخ العمود مش متمكّن مستقيم: Ld {0} مم مقابل {1} مم متاحة، يعني ناقص {2} مم. اللي ينفع: عمود بعمق {3} مم، أو سيخ مش أكبر من {4} مم، أو سنّارة عند الطرف.',
  'in the joint': 'في الوصلة',
  'Longitudinal bars': 'حديد طولي',
  'Hoops and stirrups': 'كانات وأساور',
  'Dimensions and cover': 'الأبعاد والغطاء',
  '6-8-2-2-3 · THE COLUMN AT THE JOINT':
      '\u20666-8-2-2-3\u2069 · العمود عند الوصلة',
  '6-8-2-3-2 · THE COLUMN AT THE JOINT':
      '\u20666-8-2-3-2\u2069 · العمود عند الوصلة',
  'CODE, p.6-66': 'الكود، ص. \u20666-66\u2069',
  'CODE, p.6-84': 'الكود، ص. \u20666-84\u2069',
  'CODE, p.6-87': 'الكود، ص. \u20666-87\u2069',
  'GEOMETRY ONLY': 'هندسة بس، مفيش حساب',
  'AXES ONLY': 'محاور بس، مفيش حساب',
  'Hoop diameter': 'قطر الكانة',
  'Hoop spacing': 'تباعد الكانات',
  'Legs per hoop': 'أرجل الكانة',
  'Hoops across the joint': 'عدد الكانات على عمق الوصلة',
  'Joint depth tied': 'عمق الوصلة المربوط',
  'Confinement, 0.75 of the joint face': 'الإحاطة، 0.75 من وش الوصلة',
  'Eq [6-58] fails: the clause\'s answer is to enlarge the joint, not to add steel.':
      'معادلة [⁦6-58⁩] مش متحققة: حل البند هو توسيع الوصلة، مش زيادة حديد.',
  'It needs A_j = {0} mm2, so b_j = {1} mm, which at this column depth is a beam {2} mm wide or a column {3} mm deep.': 'محتاجة A_j = {0} مم²، يعني b_j = {1} مم، واللي عند عمق العمود ده معناه كمرة بعرض {2} مم أو عمود بعمق {3} مم.',
  'The joint is the part of the column inside the beam\'s depth, 6-6 on printed 6-64.':
      'الوصلة هي الجزء من العمود اللي جوه عمق الكمرة، بند ⁦6-6⁩ في ص.⁦6-64⁩.',
  'INFLUENCE LINES': 'خطوط التأثير',
  'LOAD DISTRIBUTION': 'توزيع الأحمال',
  'A unit load walks the bay and the frame is solved at every position. The line is the answer per kN of live load at that place: its peak says where to put the live load, and its sign says whether that place helps or hurts.': 'حمل وحدة بيتحرك على البحر والإطار بيتحل عند كل موضع. الخط هو النتيجة لكل كيلونيوتن حي عند المكان ده: أعلى قيمة بتقول حط الحي فين، وإشارتها بتقول المكان ده بيساعد ولا بيضر.',
  'The same frame with the dead load on the whole bay and the live load on the whole bay, on the left half, and on the right half. The full-span case splits the load in half and hides the case that does not.': 'نفس الإطار والحمل الدائم على البحر كله، والحيّ على البحر كله، وعلى النصف الشمال، وعلى النصف اليمين. حالة البحر الكامل بتقسم الحمل نصين وبتخفي الحالة اللي مش نصين.',
  'Unit load at': 'حمل الوحدة عند',
  'The line there': 'قيمة الخط عند النقطة دي',
  'The ordinate is per kN of unit load, not scaled to 1.00: at midspan this line reads {0} kN·m/kN, against 0.75 for a beam fixed at both ends and 1.50 for a simple beam. The frame sits between the two because its joints rotate.': 'الرسمة بقيم لكل kN من حمل الوحدة، مش معايَرة على 1.00: عند منتصف البحر الخط بيقرا {0} kN·m/kN، مقابل 0.75 لكمرة مثبتة من الطرفين و1.50 لكمرة بسيطة. الإطار بين الاتنين لأن وصلاته بتلف.',
  'Peak': 'أعلى قيمة',
  'Peak at': 'أعلى قيمة عند',
  'Lowest': 'أقل قيمة',
  'Governing column axial': 'الحمل المحوري الحاكم للعمود',
  '(left / right)': '(شمال / يمين)',
  'left': 'شمال',
  'right': 'يمين',
  'Dead + live over the whole bay': 'دائم + حيّ على البحر كله',
  'Dead everywhere, live on the left half':
      'دائم على البحر كله، وحيّ على النصف الشمال',
  'Dead everywhere, live on the right half':
      'دائم على البحر كله، وحيّ على النصف اليمين',
  'Live on one half puts {0} of the load on the loaded column, against {1} on the full span.': 'الحيّ على نصف واحد بيحمل عموده {0} من الحمل، مقابل {1} لما يكون على البحر كله.',
  'M midspan': 'عزم منتصف البحر',
  'M joint': 'عزم الوصلة',
  'M column': 'عزم العمود',
  'Q column': 'قص العمود',
  'R left': 'رد الفعل الشمالي',
  'R right': 'رد الفعل اليميني',
  'this project has no design load: {0} is not entered. The loads screen takes it, and this row fills itself from the load that results': 'هذا المشروع ليس له حمل تصميم: {0} غير مدخل. شاشة الأحمال تأخذه، وهذا الصف يمتلئ من الحمل الناتج',
  'The clause asks for these five. The code cannot check any of them from the model, so each is yours to confirm, and the wording is ': 'البند يطلب هذه الخمسة. الكود لا يستطيع التحقق من أي منها من الموديل، فكل واحدة عليك تأكيدها، والصياغة هي ',
  'The plan placed {0} off the grid: {1}. They are in the model and drawn in the 3D, and they are not designed on this sheet: no frame carries them. The frames are one plane per grid line, and the beams run on the grid, so no beam reaches these.': 'المسقط وضع {0} خارج الشبكة: {1}. هم في الموديل ومرسومون في ثلاثي الأبعاد، وليسوا مصممين في هذا الجدول: لا إطار يحملهم. الإطارات مستوى واحد لكل خط شبكة، والكمرات تسير على الشبكة، فلا كمرة تصل إليهم.',
  'Factored / service ratio: {0} — this is the ceiling of Tables!C101, not the ratio of this project\'s loads.': 'نسبة التصميم إلى الخدمة: {0} — هذه سقف \u2068Tables!C101\u2069، وليست نسبة أحمال هذا المشروع.',
  'Factored / service ratio: {0} — from this project\'s own loads (ultimate floor load / service floor load).': 'نسبة التصميم إلى الخدمة: {0} — من أحمال هذا المشروع نفسه (حمل الدور النهائي ÷ حمل الدور الخدمي).',
  'NOT VERIFIED - DO NOT USE FOR FINAL DESIGN\nwu is not known: the Loads screen has a box empty, so no panel is designed here': 'غير متحقق — لا يستخدم للتصميم النهائي\nwu غير معروف: في شاشة الأحمال خانة فارغة، فلا تصمم بلاطة هنا',
  'NOT VERIFIED - DO NOT USE FOR FINAL DESIGN\nwu = {0} kN/m², the project\'s own design load': 'غير متحقق — لا يستخدم للتصميم النهائي\n\u2068wu\u2069 = {0} ك.نيوتن/م²، حمل التصميم الخاص بالمشروع',
  'Q max at the service load against Q allowable. The allowable is a geotechnical input and the service load is an input, so nothing here is converted.': 'أقصى Q عند حمل الخدمة مقابل Q المسموح. المسموح مدخل جيوتقني وحمل الخدمة مدخل، فلا شيء هنا محول.',
  'No service load: the allowable capacity is a service value and the ultimate load is not one. Q max is {0} kN at the ultimate load. Enter P_s (and M_s when there is a moment); converting P_u is a guessed service load.': 'لا حمل خدمة: القدرة المسموحة قيمة خدمية والحمل النهائي ليس كذلك. أقصى Q هو {0} ك.نيوتن عند الحمل النهائي. أدخل P_s (و M_s عند وجود عزم)؛ تحويل P_u حمل خدمة مخمن.',
  'No service pile load, so uplift cannot be read. The ultimate load does not settle it either: uplift is a service phenomenon.': 'لا حمل خدمة على الخازوق، فلا يمكن قراءة الرفع. الحمل النهائي لا يحسمه أيضا: الرفع ظاهرة خدمية.',
  'A pile is in uplift by {0} kN. cl. 6-7-5-1-3 requires top steel for the tension moment, and this engine does not design it: the cap is not checked until that steel is designed or the uplift is removed.': 'خازوق تحت رفع مقداره {0} ك.نيوتن. البند 6-7-5-1-3 يطلب حديدا علويا لعزم الشد، وهذا المحرك لا يصممه: القاعدة لا تفحص حتى يصمم ذلك الحديد أو يزال الرفع.',
  'the member {0} ends at ({1}, {2}) with no column there: nothing carries that end':
      'العضو {0} ينتهي عند ({1}, {2}) ولا عمود هناك: لا شيء يحمل هذه النهاية',
  'not decided: {0} walls meet at ({1}, {2}). Draw the outline through two of them and this line says which.': 'غير محسوم: {0} حوائط تلتقي عند ({1}, {2}). ارسم الحد الخارجي عبر اثنين منها وهذا الخط يقول أيهما.',
  'not closed: a gap of {0} m between ({1}, {2}) and ({3}, {4})':
      'غير مغلق: فجوة {0} م بين ({1}, {2}) و ({3}, {4})',
  'columns from the grid: {0}; the {1} placed on the plan are on grid points, so none was added': 'أعمدة من الشبكة: {0}؛ ال{1} الموضوعة على المسقط على نقاط الشبكة، فلم يضف أي منها',
  '{0} of {1} walls are placed on the plan: the rest have no place yet':
      '{0} من {1} حيطة متحطة على المسقط: الباقي لسه ملهوش مكان',
  'the grid places the columns: a drawn column is not stored yet':
      'الشبكة بتحط الأعمدة: العمود المرسوم لسه مش متخزن',
  'the beams run between the columns: a drawn beam is not stored yet':
      'الكمرات بتمشي بين الأعمدة: الكمرة المرسومة لسه مش متخزنة',
  'No footing is designed yet. The depth, the steel and the pressure all come from the values listed above. Enter them and the design appears; the haunch thickness is on the INPUTS tab.': 'مفيش قاعدة متصممة لسه. العمق والحديد والضغط كله جاي من القيم اللي فوق. اكتبها والتصميم يظهر؛ وسمك الهامة في تاب INPUTS.',
  'Not set. 400 mm is the engine suggestion, not this project number: the footing depth is designed on it and the strip at the top says so until you enter one.': 'مش مكتوب. 400 مم اقتراح المحرك، مش رقم المشروع ده: عمق القاعدة بيتصمم عليه والشريط اللي فوق بيقول كده لحد ما تكتبه.',
  'The footing depth is never less than this, and the thickness that governs is printed with the row that won.':
      'عمق القاعدة مش بيقل عن ده أبدا، والسمك الحاكم مطبوع مع السطر اللي كسب.',
  'No panel is designed yet. The project has not set the values listed above. Enter them on the INPUTS tab.': 'مفيش بلاطة متصممة لسه. المشروع مش كاتب القيم اللي فوق. اكتبها في تاب INPUTS.',
  'table (6-2-a): below one on every printed row. The note in the code on where the remainder goes is not read in this app, so this screen does not say.': 'جدول (6-2-a): أقل من واحد في كل سطر مطبوع. الملاحظة اللي في الكود عن مصير الباقي مش متقرأة في التطبيق ده، فالشاشة مش بتقول حاجة عنها.',
  'table (6-2-b): exactly one, the whole load on the two directions':
      'جدول (6-2-b): واحد بالظبط، الحمل كله على الاتجاهين',
  'A complete flange with a live load above 5 kN/m² has no printed alpha and beta: the code sends it to table (6-3), which is the flat slab thickness table. That panel is refused rather than distributed with (6-2-a).': 'الشفة الكاملة مع حمل حي أعلى من 5 كN/م² ملهاش ألفا وبيتا مطبوعة: الكود بيحولها لجدول (6-3)، اللي هو جدول سمك البلاطة المسطحة. البلاطة دي بتترفض ومش بتتوزع بجدول (6-2-a).',
  'not a design: the review above says why, and the spacing this row would print is the minimum fallback': 'مش تصميم: المراجعة اللي فوق بتقول السبب، والمسافة اللي السطر ده بيطبعها هي أقصى مسافة يسمح بها الحد الأدنى للحديد، مش مسافة مصممة.',
  // The bar schedule's refusal: the one page whose output is cut from, and the
  // names of the inputs it refuses to print without.
  'This page is not printed yet. The project has not set:':
      'الصفحة دي لسه مش هتتطبع. المشروع مش كاتب:',
  'The bars are cut from this page, so nothing is printed until these are entered.':
      'الحديد بيتقطع من الصفحة دي، فمفيش طباعة لحد ما دي تتكتب.',
  'exposure class': 'فئة التعرض',
  'aggregate type': 'نوع الركام',
  'slab cover': 'غطاء البلاطة',
  'beam cover': 'غطاء الكمرة',
  'column cover': 'غطاء العمود',
  'footing cover': 'غطاء القاعدة',
  'fire period': 'زمن مقاومة الحريق',
  'slab thickness': 'سمك البلاطة',
  // The portal frame's joint note.
  "The joint is the part of the column inside the beam's depth, 6-6 on printed 6-64. k_j is table (6-15) on printed 6-67, read on continuity and on the faces the beams surround - two separate questions, and the type (1) or (2) of 6-6-2 is a third: it sets lambda to 1.0 or 1.25 in Eqs [6-57a] and [6-57b], never 1.5, which belongs to the shear walls of 6-8-3.": "الوصلة هي الجزء من العمود اللي جوه عمق الكمرة، بند ⁦6-6⁩ على المطبوع ⁦6-64⁩. و\u2068k_j\u2069 جدول (⁦6-15⁩) على المطبوع ⁦6-67⁩، بيتقري على الاستمرارية وعلى الأوش اللي الكمرات بتحيطها، سؤالين منفصلين، ونوع (1) أو (2) بتاع ⁦6-6-2⁩ سؤال تالت: بيحدد \u2068lambda\u2069 ب1.0 أو 1.25 في المعادلتين [6-57a] و[6-57b]، ومش 1.5 اللي بتاعة حوائط القص في ⁦6-8-3⁩.",
  // The portal frame's joint note.
  "The cover is his workbook's 50 mm and the depth to the steel is one and a half bar diameters, so every thickness here is the thickness his own sheet prints. The corrected rule - Table 4-13 and one bar diameter - is the second chip, and it comes out thinner.": 'الغطاء 50 مم زي ورقته، والعمق للحديد سيخ ونصف، فكل سمك هنا هو السمك اللي ورقته بتطبعه. القاعدة المصححة، جدول 4-13 وسيخ واحد، هي الشريحة التانية، وبتطلع أنحف.',
  // Footings: the cover the screen prints, with its table and its page.
  'The cover is exposure class {0}: {1} mm from Table 4-13 p 4-72, the general column for beams, columns and footings, and never less than the largest bar. {2} governs.': 'الغطاء لقسم التعرض \u2068{0}\u2069: \u2068{1}\u2069 مم من جدول ⁦4-13⁩ ص ⁦4-72⁩، العمود العام للكمرات والأعمدة والقواعد، ومش أقل من أكبر سيخ. \u2068{2}\u2069 هو الحاكم.',
  // Stairs
  'The other tabs are empty because there is no stair: the space refused this one, and a schedule drawn for it would be a schedule for a stair the opening cannot hold. Change the opening or the floor height and the tabs fill in.': 'التلات تابات التانية فاضية لأنه مفيش سلم: المساحة رفضته، وجدول مرسوم له يبقى جدول لسلم الفتحة مش شايلاه. غير الفتحة أو منسوب الدور والتابات تتملي.',
  'A cantilever puts every main bar at the top face, over the beam it hangs from. The other three put them at the bottom with a crank at the kink.': 'الكابولي بيحط كل الأسياخ الرئيسية في الوش العلوي، فوق الكمرة اللي معلق منها. والتلاتة التانيين بيحطوها في الوش السفلي بمقص عند الكسر.',
  "A cantilever's whole moment arrives at the beam it hangs from, so that depth is what its top bars are anchored into. Take it from the beam in the model; 0 means the app does not know it, and the anchorage check then asks instead of guessing.": 'عزم الكابولي كله بيوصل للكمرة اللي معلّق منها، فعمقها هو اللي بيتثبّت فيه الأسياخ العلوية. خُده من الكمرة في الموديل؛ والصفر معناه إن التطبيق مش عارفه، وساعتها فحص التثبيت بيسأل بدل ما يخمّن.',
  // The stair engine's own sentences.
  //
  // The engine prints these, not only the screen: the sheet is built from the
  // engine's words, so a translation wrapped around the screen would leave the
  // paper in English. Every one is a template with slots, filled after the
  // translation is chosen, so the numbers land where the Arabic sentence wants
  // them and each number is isolated so a right-to-left line cannot reorder it.
  'Stair width {0} is under the {1} the building code asks at {2} units on the floor.': 'عرض السلم \u2068{0}\u2069 أقل من \u2068{1}\u2069 اللي بيطلبها كود البناء عند \u2068{2}\u2069 وحدة في الدور.',
  // The saw-tooth's own section, in the words the screen says it in.
  'A saw-tooth\'s soffit falls to t2 at every riser and returns to t1 at every nose, so its section is not one thickness: the section, the minimum steel and the weight are computed on t_av = (t1 + t2) / 2, and the drawing prints all three.': 'وش السلم المسنن بينزل ل t2 عند كل ناهض ويرجع ل t1 عند كل أنف، فمقطعه مش سماكة واحدة: المقطع وأقل حديد والوزن بيتحسبوا على t_av = (t1 + t2) / 2، والرسم بيطبع التلاتة.',
  't1 at the nose': 't1 عند الأنف',
  't2 at the riser': 't2 عند الناهض',
  'No riser and going in the band fits a {0} rise: the closest is {1} riser with a {2} going.': 'مفيش قائمة ونائمة جوه المدى بيستوعبوا ارتفاع \u2068{0}\u2069: الأقرب \u2068{1}\u2069 قائمة مع \u2068{2}\u2069 نائمة.',
  'A {0} rise needs {1} risers, which is more than three flights of {2} can carry.': 'ارتفاع \u2068{0}\u2069 محتاج \u2068{1}\u2069 قائمة، وده أكتر من تلات قلبات ب\u2068{2}\u2069.',
  'Clear height over the flight is {0}, under the {1} the building code asks.': 'الارتفاع الصافي فوق القلبة \u2068{0}\u2069، أقل من \u2068{1}\u2069 اللي بيطلبها كود البناء.',
  'The opening gives {0} of run and the closest compliant stair needs {1}, {2} short.': 'الفتحة بتدي \u2068{0}\u2069 جري، وأقرب سلم مطابق محتاج \u2068{1}\u2069، أي ناقص \u2068{2}\u2069.',
  'The opening gives {0} of width and the closest compliant stair needs {1}, {2} short.': 'الفتحة بتدي \u2068{0}\u2069 عرض، وأقرب سلم مطابق محتاج \u2068{1}\u2069، أي ناقص \u2068{2}\u2069.',
  '{0} risers of {1} with a {2} going, {3}':
      '\u2068{0}\u2069 قائمة ب\u2068{1}\u2069 ونائمة \u2068{2}\u2069، {3}',
  'one straight flight': 'قلبة واحدة مستقيمة',
  'two flights of {0} and {1} with a {2} half landing':
      'قلبتين \u2068{0}\u2069 و\u2068{1}\u2069 وبسطة وسطية \u2068{2}\u2069',
  'three flights of {0} with a {1} landing':
      'تلات قلبات \u2068{0}\u2069 وبسطة وسطية \u2068{1}\u2069',
  'an arrangement this app does not model': 'ترتيب التطبيق مش بيحسبه',
  'Fits: {0}, {1}, inside {2} of the {3} opening.':
      'يدخل: {0}، {1}، جوه {2} من فتحة {3}.',
  'Does not fit: {0}. {1}': 'مش بيدخل: {0}. {1}',
  'Does not fit: {0} needs more room than the opening gives.':
      'مش بيدخل: {0} محتاج مساحة أكتر من اللي الفتحة بتديها.',
  // A stair the space refused: the detailing says so instead of indexing an
  // empty list of flights.
  'This stair is not detailed: the space refused it. {0}':
      'السلم ده مش مفصّل: المساحة رفضته. {0}',
  'THE 2025 PRINT HAS NO DESIGN CLAUSE FOR STAIRS. The flight is designed as a one-way solid slab under 6-2-1-1-1, 6-2-1-2 and 6-2-1-3. Nothing here is a code check for a stair, and no clause is cited that those slab clauses do not say.': 'مطبوع \u20682025\u2069 ليس فيه بند تصميم للسلم. والقلبة تصمم كبلاطة مصمتة باتجاه واحد تحت \u20686-2-1-1-1\u2069 و\u20686-2-1-2\u2069 و\u20686-2-1-3\u2069. ولا شيء هنا فحص كودي لسلم، ولا يستشهد ببند لا تقوله بنود البلاطات دي.',
  'The live load is taken on the plan projection, as the code states it. The reference applies cos to the inclined surface, which is 13.6 percent lower at 30 degrees; that is a different reading and it is not applied here.': 'الحمل الحي مأخوذ على المسقط الأفقي، كما ينص الكود. والمرجع يضرب في جيب تمام الزاوية على السطح المائل، وهذا أقل ب\u206813.6\u2069٪ عند \u206830\u2069 درجة؛ وهو قراءة مختلفة ولا يطبق هنا.',
  'Where the numbers come from: the executive regulations of the Egyptian unified building law 119/2008, article 100, read from a free published copy of the regulation, not from an official print. The numbers agree with what engineers work to; formal verification needs the paper edition. They are building regulations, not a design code: the design clauses are ECP 203 below, and the two are kept apart on this screen and on the sheet.': 'من أين جاءت الأرقام: اللائحة التنفيذية لقانون البناء الموحد المصري رقم \u2068119\u2069 لسنة \u20682008\u2069، المادة \u2068100\u2069، مقروءة من نسخة منشورة مجانية للائحة لا من مطبوع رسمي. والأرقام متسقة مع ما يعمل به المهندسون؛ والتحقق الرسمي يحتاج نسخة ورقية. وهي اشتراطات بنائية لا كود تصميم: بنود التصميم هي \u2068203\u2069 أدناه، والاثنان مفصولان على هذه الشاشة وعلى اللوحة.',
  'The building code is the executive regulations of the Egyptian unified building law 119/2008, article 100: the going not less than 270 mm, the riser not more than 170 mm, not more than 14 risers before a landing of at least four goings, 2.10 m of clear height over any step, and the stair width by the number of units on the floor. The comfort relation 2R + T is practice: no clause of the code states it, and it is labelled practice wherever it is printed.': 'كود البناء هو اللائحة التنفيذية لقانون البناء الموحد المصري رقم \u2068119\u2069 لسنة \u20682008\u2069، المادة \u2068100\u2069: النائمة لا تقل عن \u2068270\u2069 مم، والقائمة لا تزيد عن \u2068170\u2069 مم، ولا يزيد عدد الدرجات المتوالية عن \u206814\u2069 درجة تليها صدفة لا يقل عرضها عن أربع نوائم، والارتفاع الصافي فوق أي درجة \u20682.10\u2069 م، وعرض السلم بحسب عدد الوحدات في الدور. وعلاقة الراحة \u20682R + T\u2069 أصل تفصيل: لا بند في الكود ينص عليها، وتكتب «أصل تفصيل» حيث تطبع.',
  'The 2025 print has no design clause for stairs. The flight is designed as a one-way solid slab under 6-2-1-1-1, 6-2-1-2 and 6-2-1-3, which is what his own sheet does and what this screen does. No clause is cited here that the sheet does not cite.': 'مطبوع \u20682025\u2069 ليس فيه بند تصميم للسلم. والقلبة تصمم كبلاطة مصمتة باتجاه واحد تحت \u20686-2-1-1-1\u2069 و\u20686-2-1-2\u2069 و\u20686-2-1-3\u2069، وهو ما يفعله شيتك وما تفعله هذه الشاشة. ولا يستشهد هنا ببند لا يستشهد به الشيت.',
  'The views disagree about the direction of travel, so this drawing is wrong.':
      'اللوحات مختلفة في اتجاه الصعود، فالرسمة غلط.',
  'The plan arrow, the side view slope and the elevation flights are drawn from one geometry, so the three cannot disagree: a test reads the direction out of all three and fails when they differ.': 'سهم المسقط وميل السايد فيو وقلبات الإليفيشن مرسومة من هندسة واحدة، فلا يمكن أن تختلف الثلاثة: فيه تست بيقرأ الاتجاه من التلاتة ويفشل لو اختلفوا.',
  'The stair is laid out from the space, not from a waist typed first: change the opening or the storey height and the riser, the going, the flights and the landing all follow.': 'السلم بيتحدد من المساحة، مش من سماكة مكتوبة الأول: غير الفتحة أو ارتفاع الدور، وتتبعه القائمة والنائمة والقلبات والبسطة.',
  // Charts — the interaction room
  'Charts': 'الرسومات البيانية',
  'Interaction, live': 'تفاعل حي مع التصميم',
  'CHARTS / INTERACTION': 'الرسومات البيانية / التفاعل',
  // The eyebrow of a sheet names the module and the tab under it. These are
  // the ones the screens that moved to the shared bar needed: an eyebrow with
  // no entry here reads as English inside an Arabic app.
  'ANALYSIS / ONE FRAME PER GRID LINE': 'التحليل / إطار واحد لكل محور',
  'BUILDING / THE MODEL IN THREE DIMENSIONS': 'المبنى / الموديل ثلاثي الأبعاد',
  'GEOTECH / BOREHOLES AND FOUNDATION RECOMMENDATION':
      'الجسات / التوصية وتوصية الأساس',
  'INPUTS / THE PROJECT NUMBERS': 'المدخلات / أرقام المشروع',
  'NEW PROJECT / A NAME AND A PLACE': 'مشروع جديد / اسم ومكان',
  'PANEL TABLE / BY PANEL': 'جدول البلاطات / بلاطة ببلاطة',
  'ABOUT / OWNERSHIP AND LICENCE': 'عن التطبيق / الملكية والترخيص',
  'BEAM LINE / NOT DESIGNED': 'كمرة / مش مصممة',
  'LIVE': 'حي',
  'COLUMN M–N': 'العمود M–N',
  'BIAXIAL': 'ثنائي الاتجاه',
  'INSIDE': 'جوه',
  'OUTSIDE': 'بره',
  'OUTSIDE BY': 'بره بنسبة',
  'The section carries at this axial': 'المقطع بيشيل عند الحمل ده',
  'axial capacity': 'قدرة الحمل المحوري',
  'The axial alone is over the capacity': 'الحمل المحوري لوحده أعلى من القدرة',
  'against': 'مقابل',
  'Raw demand': 'الطلب الخام',
  'shown, not used for the verdict': 'معروض، ومش بيحكم',
  'THE SECTION THE CURVE IS DRAWN FOR': 'المقطع اللي المنحنى مرسوم عليه',
  'b (mm)': 'b (مم)',
  'h (mm)': 'h (مم)',
  'bars': 'عدد الأسياخ',
  'ring': 'التسليح',
  'steel': 'الحديد',
  'Back to the row': 'ارجع لسطر الجدول',
  'More steel': 'زيادة التسليح',
  'A bigger section': 'مقطع أكبر',
  'carries': 'بيشيل',
  'utilisation': 'الاستغلال',
  'row utilisation': 'استغلال السطر',
  'governed by': 'بيحكم فيه',
  'the axial': 'الحمل المحوري',
  'the biaxial chord': 'الخط الثنائي',
  'biaxial chord': 'الخط الثنائي',
  'demand': 'الطلب',
  'over': 'زيادة',
  'the curve is drawn for': 'المنحنى مرسوم على',
  'the row is': 'والسطر',
  'is over the code maximum': 'أعلى من حد الكود',
  'the steel ceiling': 'حد الحديد',
  'ceiling': 'الحد',
  'UNBUILDABLE': 'مش قابل للتنفيذ',
  'UNDER-MINIMUM': 'أقل من الحد الأدنى',
  'The moment is printed once, as the diagram\'s own read at this axial: the closed form at the solved depth comes to a different last digit, and two numbers for one state on one screen is worse than one number read off the drawing.': 'العزم مطبوع مرة واحدة، كقراءة الرسمة عند نفس المحور: الصيغة المقفولة عند العمق المحلول بتطلع رقم مختلف في آخر خانة، ورقمين لحالة واحدة على شاشة واحدة أسوأ من رقم واحد مقروء من الرسمة.',
  'AT CAPACITY': 'على القدرة بالظبط',
  'SAGGING': 'ساج',
  'HOGGING': 'هوج',
  'at': 'عند',
  'under': 'أقل من',
  'maximum, not a solution': 'الحد الأقصى — مش حل',
  'BEAMS': 'الكمرات',
  "No walls in this project yet: the diagram is the wall's, so there is nothing to draw.":
      'مفيش حوائط في المشروع ده لسه: المنحنى منحنى الحائط، فمفيش حاجة تترسم.',
  "The wall's moment route is the column section (cl. 6-4-2 to 6-4-6). Shear is not on this diagram: section 6-5 has one clause for it and no screen computes it.": 'مسار العزم للحائط هو مقطع العمود (⁦6-4-2⁩ ل⁦6-4-6⁩). والقص مش على الرسم ده: القسم ⁦6-5⁩ فيه بند واحد له، ومفيش شاشة بتحسبه.',
  'the section carries at this axial': 'المقطع بيشيل عند الحمل ده',
  'sagging': 'ساج',
  'hogging': 'هوج',
  'spacing': 'المسافة',
  'As,min': 'أقل حديد',
  'the section is full at': 'المقطع بيتملي عند',
  'steel outside the minimum and maximum': 'الحديد بره الحد الأدنى والأقصى',
  'concrete alone': 'الخرسانة لوحدها',
  'ceiling (Eq 4-27)': 'الحد الأعلى (⁦4-27⁩)',
  'No beam lines in this project yet.': 'مفيش خطوط كمرات في المشروع ده لسه.',
  "the ring is the engine's, from this section and this load":
      'التسليح من المحرك، من المقطع والحمل دول',
  'raised for slenderness and the minimum eccentricity, which is what the row checks':
      'مرفوع للنحافة وللانحراف الأدنى، وده اللي السطر بيفحصه',
  'the axial alone is': 'الحمل المحوري لوحده',
  'the axial is': 'الحمل المحوري',
  'its capacity': 'من قدرته',
  'the chord is the biaxial check; the row is governed by':
      'الخط هو فحص الاتجاهين؛ والسطر بيحكم فيه',
  'this chord': 'الخط ده',
  'inside at': 'جوه عند',
  'still outside at': 'لسه بره عند',
  'margin': 'هامش',
  'group': 'مجموعة',
  'section': 'مقطع',
  'inside': 'جوه',
  'still outside': 'لسه بره',
  'Nothing on the grid tried brings it inside: the axial itself is over.': 'مفيش حاجة في المدى اللي جربته بترجعه جوه: الحمل المحوري نفسه أعلى من القدرة.',
  'the chord is the check the row runs': 'الخط ده هو الفحص اللي السطر بيعمله',
  'M': 'عزم',
  'N': 'محوري',
  // Walls
  'No walls in this project yet: these four are the demo set, and they are not his building.': 'لا حوائط في هذا المشروع بعد: الأربعة الظاهرة هي مجموعة تجريبية، وليست مبناه.',
  'The list opens on the wall that needs attention first. A wall can clear its capacity by Eq 6-56 and still fail the moment route, and the row shows both rather than one summary.': 'القائمة تفتح على الحائط الذي يحتاج الانتباه أولا. والحائط قد يجتاز فحص قدرته بمعادلة \u20686-56\u2069 ويظل راسبا في مسار العزم، والسطر يعرض الاثنين لا خلاصة واحدة.',
  'In-plane shear is not computed. Section 6-5 has one shear clause, 6-5-3-6 (p 6-64), and it is for walls treated as plain concrete, waived when the horizontal shear is under 0.25 of the axial or the working shear stress is under 0.40 N/mm2. Nothing on this screen is a shear pass for a reinforced wall.': 'القص في المستوى غير محسوب. البند \u20686-5\u2069 فيه بند قص واحد، \u20686-5-3-6\u2069 (ص \u20686-64\u2069)، وهو لحائط يعامل كخرسانة عادية، ويعفى منه إذا كان القص الأفقي أقل من \u20680.25\u2069 من المحوري أو إجهاد القص العامل أقل من \u20680.40\u2069 نيوتن/مم². ولا شيء في هذه الشاشة يمثل نجاحا في القص لحائط مسلح.',
  'The design alternates between two sizes on {0}: the moments solved on the smaller size ask for the larger, and on the larger they ask for the smaller. Each is held at the larger of its pair, which carries its own demand.': 'التصميم يتراوح بين مقاسين عند {0}: العزوم المحلولة على المقاس الأصغر تطلب الأكبر، وعلى الأكبر تطلب الأصغر. وكل منها مثبت على الأكبر من الزوجين، وهو الذي يحمل طلبه.',
  'the share of W_av the beams spanning the short way take':
      'نصيب الكمرات اللي شغالة في الاتجاه القصير من W_av',
  'alpha + beta = 1 by the formula, not by the code':
      'ألفا + بيتا = 1 بالمعادلة، مش بالكود',
  'q_u': 'q_u',
  'q_umax': 'q_umax',
  'Every group is REVIEW for one reason, and it is the cover, not the section: {0} mm provided against the {1} mm \u2068جدول ⁦٢-٢٨⁩\u2069 asks at {2} h. The arithmetic of each section passes; the cover is short.': 'كل مجموعة مراجعة لسبب واحد، وهو الغطاء لا المقطع: {0} مم مقدمة مقابل {1} مم يطلبها جدول ⁦2-28⁩ عند {2} ساعة. وحساب كل مقطع سليم؛ والغطاء أقل.',
  'Every group is REVIEW for one reason, and it is the cover, not the section: {0} mm provided against the {1} mm \u2068جدول 2-28\u2069 asks at {2} h. The arithmetic of each section passes; the cover is short.': 'كل مجموعة مراجعة لسبب واحد، وهو الغطاء لا المقطع: {0} مم مقدمة مقابل {1} مم يطلبها جدول 2-28 عند {2} ساعة. وحساب كل مقطع سليم؛ والغطاء أقل.',
  // The wall's place in the plan
  'WHERE IT STANDS': 'مكانه في المسقط',
  'From one point to the other, in metres on the plan. A wall runs along one grid line, so the two x values match or the two y values do. A wall with no place here is designed as before and not drawn in the 3D.': 'من نقطة إلى النقطة التانية، بالأمتار على المسقط. والحائط يمشي على خط شبكة واحد، فقيمتا x متساويتان أو قيمتا y متساويتان. والحائط اللي مفيش له مكان هنا بيتصمم زي الأول ومش بيترسم في المجسم.',
  'from x': 'من x',
  'from y': 'من y',
  'to x': 'إلى x',
  'to y': 'إلى y',
  'Place it on the grid': 'حطّه على الشبكة',
  'a suggestion from the grid, not a measurement': 'اقتراح من الشبكة، مش قياس',
  'place': 'المكان',
  'Not drawn in the 3D: this wall has no place in the plan yet. Give it where it stands, and the model draws it there.': 'مش مرسوم في المجسم: الحائط ده لسه مفيش له مكان في المسقط. حدّد مكانه، والمجسم هيرسمه هناك.',
  // The 3D view
  "This cap is the app's own, designed from the numbers the cap screen holds, not from his sheet: his file's cap sheet has C7 length, C8 width, C9 depth and C24 pile count, and nothing here reads them. Change the cap on its own screen and these bars follow; they do not follow his file.": 'هذا الكاب من التطبيق نفسه، مصمم من الأرقام التي تحتفظ بها شاشة الكاب، وليس من شيته: ورقة الكاب في ملفه فيها \u2068C7\u2069 الطول و\u2068C8\u2069 العرض و\u2068C9\u2069 العمق و\u2068C24\u2069 عدد الخوازيق، ولا شيء هنا يقرأها. غيّر الكاب في شاشته تتبع هذه الأسياخ؛ ولا تتبع ملفه.',
  "This is the app's default combined-footing input, not a footing in the building: no file is open, so nothing here is his. His file does carry a combined-footing sheet, and opening it makes these bars his footing.": 'هذا مدخل القاعدة المشتركة الافتراضي داخل التطبيق، وليس قاعدة في المبنى: لا ملف مفتوح، فلا شيء هنا له. وملفه فيه ورقة قاعدة مشتركة، وفتحها يجعل هذه الأسياخ قاعدته.',
  'Nothing is removed from the model and nothing is added to it: every column, beam and floor you entered is drawn where you put it, with the opening in the bay you marked for the stair.': 'لا شيء محذوف من المجسم ولا شيء مضاف إليه: كل عمود وكمرة وبلاطة أدخلتها مرسومة في مكانها، مع الفتحة في البيارة اللي علمتها للسلم.',
  'Nothing is removed from the model and nothing is added to it: every column, beam and floor you entered is drawn where you put it. No bay is marked for the stair, so no opening is drawn.': 'لا شيء محذوف من المجسم ولا شيء مضاف إليه: كل عمود وكمرة وبلاطة أدخلتها مرسومة في مكانها. مفيش بيارة معلمة للسلم، فمفيش فتحة مرسومة.',
  'nothing in the app or in his sheet checks the section where a bar stops: clause 4-2-5-3 item ب, Eq[4-68], printed 4-54, requires q_u <= (2/3)(q_cu cracked + q_su) at that section, stirrups there of at least A_st = 0.40 b s / f_y, and extra stirrups at d/(8 beta) over three-quarters of the depth beyond the stop. None of it is computed, so no cut-off in this set is verified against it': 'لا شيء في التطبيق ولا في شيمته يفحص القطاع الذي يتوقف عنده السيخ: البند \u20684-2-5-3\u2069 فقرة ب، معادلة \u20684-68\u2069، في الصفحة المطبوعة \u20684-54\u2069، يشترط \u2068q_u ≤ (2/3)(q_cu cracked + q_su)\u2069 عند ذلك القطاع، وكانات هناك لا تقل عن \u2068A_st = 0.40 b s / fy\u2069، وكانات إضافية بمسافة \u2068d/(8 beta)\u2069 على ثلاثة أرباع العمق بعد التوقف. ولا شيء من ذلك محسوب، فلا توقف في هذه المجموعة متحقق منه أمامه.',
  '4-2-5-4-1, item ه, printed 4-58, forbids lap splices entirely in a member under axial tension: those bars must be welded or mechanically coupled, staggered at least 750 mm apart. It is a prohibition, not a length, so no lap in this set can satisfy it by being longer': 'الفقرة ه من \u20684-2-5-4-1\u2069 في الصفحة المطبوعة \u20684-58\u2069 تمنع وصلات التراكب منعا تاما في عضو تحت شد محوري: تلك الأسياخ تلحم أو توصل ميكانيكيا، ومتدرجة بفاصل لا يقل عن \u2068750\u2069 مم. وهو منع لا طول، فلا وصلة تراكب في هذه المجموعة تفي به بأن تطول.',
  'Every bond length here is above the floor the same chapter sets for a deformed bar in 4-2-5-1, printed 4-51, the greater of 40 phi and 300 mm, so the floor governs no row on this page. The same page allows a bond length in a flexural member to be shortened in the ratio of steel required to steel provided, and no such credit is taken on any row.': 'كل طول تماسك هنا أعلى من الحد الأدنى الذي يضعه الفصل نفسه للسيخ المضلع في الصفحة المطبوعة \u20684-51\u2069، وهو الأكبر من \u206840 phi\u2069 و\u2068300\u2069 مم، فلا يحكم هذا الحد أي سطر في هذه الصفحة. والصفحة نفسها تسمح بتقصير طول التماسك في عضو معرض للانحناء بنسبة الحديد المطلوب إلى الحديد المقدم، ولا يؤخذ أي خصم من هذا النوع في أي سطر.',
  'no column lap is computed anywhere: the sheet\'s Lap column (J on Schedules) is a dash in all twelve column rows, and the app has only a quantity expression that adds 1040 mm a bar. The code asks a tension splice of 1.3 L_d = 1040 mm at φ16 (4-2-5-4-1, item ج on printed 4-58), and a column cast in stages needs one. Nothing in either product provides it, so it is recorded here rather than added silently': 'لا وصلة عمود محسوبة في أي مكان: عمود «طول التراكب» في الشيت (العمود J في Schedules) شرطة في صفوف الأعمدة الاثني عشر كلها، والتطبيق عنده تعبير كميات فقط يضيف \u20681040\u2069 مم لكل سيخ. والكود يطلب وصلة شد \u20681.3 L_d\u2069 = \u20681040\u2069 مم عند φ\u206816\u2069 (البند \u20684-2-5-4-1\u2069 فقرة ج في الصفحة المطبوعة \u20684-58\u2069)، والعمود المصبوب على مراحل يحتاجها. ولا أحد من المنتجين يوفرها، فتسجل هنا بدل أن تضاف صامتة.',
  'The steel above is the schedule\'s: the column height with no splice. His sheet\'s own cached cell for this row reads {0} kg of main steel, because its quantity expression carries a {1} mm a bar term that its Lap column leaves blank.': 'الحديد أعلاه هو حديد جدول التسليح: ارتفاع العمود بلا وصلة. أما الخلية المخزنة في شيته لهذا الصف فتقرأ \u2068{0}\u2069 كجم حديد رئيسي، لأن تعبير الكميات عنده يحمل حدا \u2068{1}\u2069 مم لكل سيخ تركه عمود «طول التراكب» فارغا.',
  'Link length: two sides each way inside a {0} mm cover, plus a 10 d hook at each end, the same rule the column engine uses for its stirrups, plus the quarter turn of each hook at the bend diameter the hook table on printed 4-52 gives for the bar: 6 phi under 25 mm, 8 phi at 25 mm and above.': 'طول الكانة: ضلعان في كل اتجاه داخل غطاء \u2068{0}\u2069 مم، زائد جنش \u206810 d\u2069 في كل طرف، وهي نفس القاعدة التي يستخدمها محرك الأعمدة لكاناته، زائد ربع لفة في كل جنش بقطر الانحناء الذي يعطيه جدول الجنشات في الصفحة المطبوعة \u20684-52\u2069 للسيخ: \u20686 phi\u2069 تحت \u206825\u2069 مم، و\u20688 phi\u2069 عند \u206825\u2069 مم وأكثر.',
  'Column splice  proposed': 'وصلة العمود: مقترحة',
  "This cap is the app's sample input, not a cap in the building. His file does carry a cap sheet, and the pile-cap screen reads its length, width, depth and pile count from C7, C8, C9 and C24; this schedule does not read those cells yet, so these bars are the engine's answer for the sample and do not pass for his cap.": 'هذا الكاب هو مدخل العيّنة داخل التطبيق، وليس كابا في المبنى. ملفه فيه ورقة كاب بالفعل، وشاشة الكاب تقرأ طوله وعرضه وسماكته وعدد الخوازيق من \u2068C7\u2069 و\u2068C8\u2069 و\u2068C9\u2069 و\u2068C24\u2069؛ وهذا الجدول لا يقرأ تلك الخلايا بعد، فالأسياخ هنا جواب المحرك على العيّنة ولا تصلح لكابه.',
  "This is the app's default combined-footing input, not a footing in the building. His file carries a combined-footing sheet, and the footing screen reads its stored cells from C7 to C45; this schedule does not read them yet, so these bars are the engine's answer for the default and do not pass for his footing.": 'هذا مدخل القاعدة المشتركة الافتراضي داخل التطبيق، وليس قاعدة في المبنى. ملفه فيه ورقة قاعدة مشتركة، وشاشة القاعدة تقرأ خلاياها المخزنة من \u2068C7\u2069 إلى \u2068C45\u2069؛ وهذا الجدول لا يقرأها بعد، فالأسياخ هنا جواب المحرك على الافتراضي ولا تصلح لقاعدته.',
  'The rows are rounded; the total is computed from the unrounded values.':
      'الصفوف مقربة، والإجمالي محسوب من القيم غير المقربة.',
  "The steel above is the schedule's: the column height, with the splice carried on its own line. His sheet's own cached cell for this row reads {0} kg of main steel.": 'الحديد أعلاه هو حديد جدول التسليح: ارتفاع العمود، والوصلة على سطرها المستقل. أما الخلية المخزنة في شيته لهذا الصف فتقرأ \u2068{0}\u2069 كجم حديد رئيسي.',
  'the allowance in his sheet, as a row of its own':
      'سماح الهدر في شيته، كسطر مستقل',
  'The percentages are his, from the Tables sheet, and they are shown rather than applied: no cut length above is inflated by them.': 'النسبتان من عنده، من ورقة «جداول Tables»، وتعرضان ولا تطبقان: لا طول قص أعلاه مرفوع بهما.',
  'With his 8% waste': 'بالهدر 8٪ عنده',
  'his allowance on steel, {0}% of the steel in these rows: {1} kg. The percentage is cell Tables!C81, and it is not folded into any element row above': 'سماح الهدر عنده على الحديد، \u2068{0}\u2069٪ من الحديد في هذه الصفوف: \u2068{1}\u2069 كجم. النسبة في الخلية \u2068Tables!C81\u2069، ولا تدمج في أي صف عنصر أعلاه.',
  'his allowance on concrete, {0}%, is cell Tables!C82. No row in this set carries a concrete volume, so there is nothing here for the percentage to act on': 'سماح الهدر عنده على الخرسانة، \u2068{0}\u2069٪، في الخلية \u2068Tables!C82\u2069. ولا صف في هذه المجموعة يحمل حجم خرسانة، فلا شيء هنا تعمل عليه النسبة.',
  'NOT IN THIS BUILDING - SAMPLE INPUT, NOT COUNTED':
      'خارج هذا المبنى — مدخلات عيّنة، غير محسوبة',
  'total excludes': 'الإجمالي لا يشمل',
  'sample elements': 'عناصر عيّنة',
  '{0} sample elements, {1} kg - not in the figure above': '\u2068{0}\u2069 عناصر عيّنة، \u2068{1}\u2069 كجم — غير داخلة في الرقم أعلاه',
  "These are the app's sample or default inputs, not elements of this building. His file carries their sheets and their screens read them; this schedule does not read those cells yet, so these bars are the engine's answer for the sample and are not priced against this building.": 'هذه مدخلات عيّنة أو قيم افتراضية داخل التطبيق، وليست عناصر في هذا المبنى. ملفه فيه أوراقها وشاشاتها تقرأها؛ وهذا الجدول لا يقرأ تلك الخلايا بعد، فالأسياخ هنا جواب المحرك على العيّنة ولا تسعر على هذا المبنى.',
  "the chooser's call from the engine's steel each face, {0} mm² in all, {6} mm² a metre over the {4} m length: phi {1} at {2} mm, {3} bars a face over the {4} m length, both faces. The area the call puts in is {5} mm², which is what the engine asked for or more": 'نداء المختار من حديد المحرك في كل وجه، \u2068{0}\u2069 مم² إجمالا، و\u2068{6}\u2069 مم² للمتر على طول \u2068{4}\u2069 م: φ\u2068{1}\u2069 بمسافة \u2068{2}\u2069 مم، و\u2068{3}\u2069 أسياخ في الوجه على طول \u2068{4}\u2069 م، في الوجهين. والمساحة التي يضعها النداء \u2068{5}\u2069 مم²، وهي ما طلبه المحرك أو أكثر.',
  'total excludes {0} sample elements: their {1} kg is printed in the block under the list, not counted here': 'الإجمالي لا يشمل \u2068{0}\u2069 عناصر عيّنة: \u2068{1}\u2069 كجم مطبوعة في البلوك أسفل القائمة، غير محسوبة هنا',
  'Counted': 'محسوبة',
  'Counted so far': 'المحسوب حتى الآن',
  "This is the steel that has been counted, not the building's steel: {0} of {1} elements carry no count yet ({2})": 'هذا هو الحديد الذي حُسب، لا حديد المبنى: \u2068{0}\u2069 من \u2068{1}\u2069 عناصر ليس لها عدد بعد (\u2068{2}\u2069)',
  "the stair engine's own mark: {0}": 'علامة محرك السلم نفسه: \u2068{0}\u2069',
  "the stair engine's own note: {0}": 'ملاحظة محرك السلم نفسه: \u2068{0}\u2069',
  'per stair, {0} flights, {1} m floor to floor, {2} mm riser and {3} mm going': 'للسلم الواحد، \u2068{0}\u2069 قلبة، \u2068{1}\u2069 م من بلاطة لبلاطة، قائمة \u2068{2}\u2069 مم ونائمة \u2068{3}\u2069 مم',
  'REVIEW: {0} - {1}': 'مراجعة: \u2068{0}\u2069 - \u2068{1}\u2069',
  "The stair is the app's own stair input: {0} m floor to floor, a {1} m opening, {2} mm riser and {3} mm going, fcu {4} and fy {5}, phi {6} at {7} mm cover. It is not read from the project file yet, so these are the module's own numbers and not a stair typed from this building.": 'السلم على مدخلات التطبيق نفسه: \u2068{0}\u2069 م من بلاطة لبلاطة، فتحة \u2068{1}\u2069 م، قائمة \u2068{2}\u2069 مم ونائمة \u2068{3}\u2069 مم، \u2068fcu {4}\u2069 و\u2068fy {5}\u2069، φ\u2068{6}\u2069 بغطاء \u2068{7}\u2069 مم. وهو لا يُقرأ من ملف المشروع بعد، فهذه أرقام الموديول نفسه وليست سلماً مكتوباً من هذا المبنى.',
  'The cover is {0} mm, the greater of the fire requirement {1} mm at {2} hours ({3}) and the durability one {4} mm, from the cover module the columns and footings read. Cover is measured to the outside of the links.': 'الغطاء \u2068{0}\u2069 مم، وهو الأكبر بين طلب الحريق \u2068{1}\u2069 مم عند \u2068{2}\u2069 ساعة (\u2068{3}\u2069) وطلب الديمومة \u2068{4}\u2069 مم، من موديول الغطاء الذي تقرأ منه الأعمدة والقواعد. والغطاء يُقاس إلى خارج الكانات.',
  "fcu {0} and fy {1} are the app's own values for every element in this set: no fcu is read from the project file yet, and the stair was carrying the engine's own 25 until it was given the same concrete as the rest.": '\u2068fcu {0}\u2069 و\u2068fy {1}\u2069 هما قيم التطبيق لكل عنصر في هذه المجموعة: لا يُقرأ \u2068fcu\u2069 من ملف المشروع بعد، والسلم كان على \u206825\u2069 الخاصة بالمحرك حتى أُعطي نفس خرسانة الباقي.',
  'The cover is {0} mm: the greater of the fire requirement {1} mm at {2} hours ({3}) and the durability one {4} mm, from the cover module the columns and footings read. Durability governs here. Cover is measured to the outside of the links.': 'الغطاء \u2068{0}\u2069 مم: الأكبر بين طلب الحريق \u2068{1}\u2069 مم عند \u2068{2}\u2069 ساعة (\u2068{3}\u2069) وطلب الديمومة \u2068{4}\u2069 مم، من موديول الغطاء الذي تقرأ منه الأعمدة والقواعد. والديمومة هي الحاكمة هنا. والغطاء يُقاس إلى خارج الكانات.',
  "The cover is {0} mm, and fire governs it: fire asks {1} mm at {2} hours ({3}). The durability value is not set, so no durability requirement is claimed and none competes with the fire one. The cover is the cover module's, the same module the columns and footings read, and it is measured to the outside of the links.": 'الغطاء \u2068{0}\u2069 مم، والحريق هو الحاكم: الحريق يطلب \u2068{1}\u2069 مم عند \u2068{2}\u2069 ساعة (\u2068{3}\u2069). وقيمة الديمومة غير مسجلة، فلا يدعى طلب ديمومة ولا ينافس طلب الحريق. والغطاء من موديول الغطاء، نفس الموديول الذي تقرأ منه الأعمدة والقواعد، ويقاس إلى خارج الكانات.',
  "The cover this stair would be built to is {0} mm, set by fire at {1} hours ({2}); the durability value is not set, so fire governs. It is the cover module's slab field, the same module the columns and footings read.": 'الغطاء الذي سيُبنى عليه هذا السلم \u2068{0}\u2069 مم، حُدّد بالحريق عند \u2068{1}\u2069 ساعة (\u2068{2}\u2069)؛ وقيمة الديمومة غير مسجلة، فالحريق هو الحاكم. وهو حقل البلاطة في موديول الغطاء، نفس الموديول الذي تقرأ منه الأعمدة والقواعد.',
  "the stair has no design to count because its space refuses it: {0}. The floor to floor is this building's own {1} m; the opening is the stair module's own {2} m, and no stair opening is read from the project yet, so the missing input is the opening, not the steel": 'السلم ليس له تصميم يُحسب لأن فضاؤه يرفضه: \u2068{0}\u2069. ومنسوب الدور هو منسوب هذا المبنى \u2068{1}\u2069 م؛ والفتحة هي فتحة موديول السلم \u2068{2}\u2069 م، ولا تُقرأ فتحة سلم من المشروع بعد، فالمدخل الناقص هو الفتحة لا الحديد.',
  "fcu {0} and fy {1} are the app's own values for every element in this set: no fcu is read from the project file yet.": '\u2068fcu {0}\u2069 و\u2068fy {1}\u2069 هما قيم التطبيق لكل عنصر في هذه المجموعة: ولا يقرأ \u2068fcu\u2069 من ملف المشروع بعد.',
  'the waste allowance, as a row of its own': 'سماح الهدر، كسطر مستقل',
  "the steel waste allowance, {0}% of the steel in these rows: {1} kg. The percentage is the app's own input - practice, not a code value - and it is not folded into any element row above": 'سماح هدر الحديد، \u2068{0}\u2069٪ من الحديد في هذه الصفوف: \u2068{1}\u2069 كجم. والنسبة مدخل التطبيق نفسه — ممارسة لا قيمة كود — ولا تُدمج في أي صف عنصر أعلاه.',
  "the concrete waste allowance, {0}%, is the app's own input - practice, not a code value. No row in this set carries a concrete volume, so there is nothing here for the percentage to act on": 'سماح هدر الخرسانة، \u2068{0}\u2069٪، مدخل التطبيق نفسه — ممارسة لا قيمة كود. ولا صف في هذه المجموعة يحمل حجم خرسانة، فلا شيء هنا تعمل عليه النسبة.',
  'The percentages are practice, stated as practice, and they are shown rather than applied: no cut length above is inflated by them.': 'النسبتان ممارسة، مذكورتان كممارسة، وتعرضان ولا تطبقان: لا طول قص أعلاه مرفوع بهما.',
  "a LAP splice at each casting joint, two laps a bar: 1.3 L_d from 4-2-5-4-1 item ج on printed 4-58, computed at this group's own φ{0}. L_d at φ{0}, fcu 30 and fy 400 is {1} mm, so the splice is {2} mm and the two laps are {3} mm of bar. The sheet carries one 1040 mm for every diameter, which is this same rule at φ16 only": 'وصلة تراكب عند كل فاصل صب، وصلتان لكل سيخ: \u20681.3 L_d\u2069 من البند \u20684-2-5-4-1\u2069 فقرة ج في الصفحة المطبوعة \u20684-58\u2069، محسوبة عند φ\u2068{0}\u2069 الخاص بهذه المجموعة. و\u2068L_d\u2069 عند φ\u2068{0}\u2069 و\u2068fcu 30\u2069 و\u2068fy 400\u2069 هو \u2068{1}\u2069 مم، فالوصلة \u2068{2}\u2069 مم والوصلتان \u2068{3}\u2069 مم من السيخ.',
  'NO MATERIALS': 'لا مواد',
  'the project carries no concrete grade or no steel grade, so no steel is printed for that element':
      'المشروع لا يحمل رتبة خرسانة ولا رتبة حديد، فلا يُطبع حديد لذلك العنصر',
  'the project is missing {0}, so no bar of this element can be designed from it and none is printed. Set the grade in the project, and this schedule fills itself from that one value': 'المشروع يفتقد \u2068{0}\u2069، فلا يمكن تصميم أي سيخ لهذا العنصر منه ولا يُطبع شيء. اضبط الرتبة في المشروع، وهذا الجدول يمتلئ من تلك القيمة وحدها',
  'the concrete grade (fcu)': 'رتبة الخرسانة (fcu)',
  'the steel grade (fy)': 'رتبة الحديد (fy)',
  'Not entered: {0}. No footing is scheduled, because a footing is sized on a number the project does not hold: {1}. The bearing pressure comes from the soil report and the grades from the project, and both are entered on the footings screen. A pad printed on a value nobody entered is a pad for another building, so none is printed.': 'مش مدخلة: \u2068{0}\u2069. القاعدة مش هتتجدول، لأن القاعدة بتتقاس على رقم المشروع مش حامله: \u2068{1}\u2069. قدرة التحمّل بتيجي من تقرير الجسات والرتب من المشروع، والاتنين بيتدخلوا من شاشة القواعد. قاعدة مطبوعة على قيمة محدش دخّلها هي قاعدة لمبنى تاني، فمفيش قاعدة بتتطبع.',
  'Not entered: {0}. No cap is scheduled: the capacity is q_cup ~ sqrt(fcu / gamma_c) and the steel is As ~ 1/fy, so a cap without its grades has no bars to count. Enter them on the pile cap screen.': 'مش مدخلة: \u2068{0}\u2069. الكاب مش هيتجدول: قدرته بتعتمد على \u2068q_cup ~ sqrt(fcu / gamma_c)\u2069 وحديده على \u2068As ~ 1/fy\u2069، فكاب من غير رتب مفيش حديد يتعدّ. تدخلها من شاشة الكاب.',
  'Not entered: {0}. No combined footing is scheduled: its size comes from the soil report\'s bearing pressure and its steel from the two grades, and the project holds none of them for it yet.': 'مش مدخلة: \u2068{0}\u2069. القاعدة المشتركة مش هتتجدول: مقاسها بيجي من قدرة التحمل في تقرير الجسات وحديدها من الرتبتين، والمشروع مش حامل ولا واحدة منهم لسه.',
  'Not entered: {0}. No footing is designed while anything here is missing: the depth, the steel and the pressure all come from these values. Enter them on the {1} tab.': 'مش مدخلة: \u2068{0}\u2069. القاعدة مش هتتصمم وهي ناقصة: العمق والحديد والضغط كلهم خارجين من القيم دي. تدخلها من تبويب \u2068{1}\u2069.',
  'the bearing pressure from the soil report': 'قدرة التحمل من تقرير الجسات',
  'the concrete grade f_cu': 'رتبة الخرسانة fcu',
  'the steel grade f_y': 'رتبة الحديد fy',
  'the dead to live load ratio, from the loads screen':
      'نسبة الأحمال الميتة إلى الحية، من صفحة الأحمال',
  'the footing haunch thickness': 'شطفة القاعدة',
  'The concrete grade is the project\'s, entered once and read by every element: it is on the slab screen with f_y. The cover is the cover module\'s, on the inputs screen. Enter the grade and the flight is designed; nothing here is designed on a default.': 'رتبة الخرسانة هي رتبة المشروع، تدخل مرة ويقرأها كل عنصر: هي على شاشة البلاطة مع fy، والغطاء غطاء وحدة الغطاء على شاشة المدخلات. أدخل الرتبة فيصمم القلبة؛ ولا شيء هنا يصمم على قيمة افتراضية.',
  'مش مدخلة: {0}.\nNo footing is designed yet: the depth, the steel and the pressure all come from these values. Enter them and the design appears; the haunch thickness is on the INPUTS tab.': 'مش مدخلة: \u2068{0}\u2069.\nلا تصمم قاعدة بعد: العمق والحديد والضغط كلها تأتي من هذه القيم. أدخلها فيظهر التصميم؛ وسمك الحوش على تبويب المدخلات.',
  'This stair is not detailed: {0} is not entered. The grade is the project\'s and the cover is the cover module\'s, so the stair waits for them rather than designing on a number of its own.': 'هذا السلم غير مفصل: \u2068{0}\u2069 غير مدخل. الرتبة رتبة المشروع والغطاء من وحدة الغطاء، فالسلم ينتظرهما بدل أن يصمم على رقم من عنده.',
  'مش مدخلة: {0}. No footing is scheduled, because a footing is sized on a number the project does not hold: {1}. The bearing pressure comes from the soil report and the grades from the project, and both are entered on the footings screen. A pad printed on a value nobody entered is a pad for another building, so none is printed.': 'مش مدخلة: \u2068{0}\u2069. لا تجدول قاعدة، لأن القاعدة تقدر على رقم لا يحمله المشروع: \u2068{1}\u2069. ضغط التحمل من تقرير التربة والرتب من المشروع، وكلاهما يدخل على شاشة القواعد. قاعدة تطبع على قيمة لم يدخلها أحد هي قاعدة لمبنى آخر، فلا تطبع.',
  'fcu {0} and fy {1} are this project\'s grades, the same two the beams and columns of this set are designed on.': 'fcu \u2068{0}\u2069 و fy \u2068{1}\u2069 هما رتبتا هذا المشروع، وهما نفس الرتبتين اللتين صممت عليهما كمرات وأعمدة هذا الجدول.',
  'fcu {0} and fy {1} are this project\'s grades: the same two the beams, columns and slabs of this set are designed on, not a stair default.': 'fcu \u2068{0}\u2069 و fy \u2068{1}\u2069 هما رتبتا هذا المشروع: نفس الرتبتين اللتين صممت عليهما كمرات وأعمدة وبلاطات هذا الجدول، لا قيمة افتراضية للسلم.',
  'elements counted': 'عناصر محسوبة',
  'of': 'من',
  'This is one schedule for {0} elements that are the same element: {1}. Their marks differ because their positions do, not because the bar does, so the count below is the count for one of them multiplied by {0}': 'هذا جدول واحد ل\u2068{0}\u2069 عناصر هي العنصر نفسه: \u2068{1}\u2069. علاماتهم مختلفة لأن مواضعهم مختلفة، لا لأن السيخ مختلف، فالعدد أدناه هو عدد واحد منهم مضروبا في \u2068{0}\u2069.',
  "the stair bars are chosen by the app's own stair engine; this row carries no length and no weight yet, because the stair's marks and their cut lengths are not wired into this schedule. That is a wiring gap, not a missing design; his workbook designs stairs on tab 29 «السلالم Stairs», a real design sheet that cites 6-2-1-1-1, 6-2-1-2 and 6-2-1-3 (pages 6-3 to 6-7) and returns a verdict, so this is a gap in the app, not a feature the product never had": 'أسياخ السلم يختارها محرك السلم داخل التطبيق؛ وهذا السطر لا يحمل طولا ولا وزنا بعد، لأن علامات السلم وأطوال قصها غير موصولة بهذا الجدول. وهذه فجوة توصيل، لا تصميم ناقص.',
  'the wall design produced no steel area, so there is nothing to choose a bar from':
      'تصميم الحائط لم ينتج مساحة حديد، فلا شيء يختار منه سيخ.',
  'The wall facing you is drawn open, and the flights are drawn through the structure so they can be seen. Nothing else is removed from the model.': 'الحائط المواجه لك مرسوم مفتوحا، والقلبات مرسومة عبر المنشأ حتى ترى. ولا شيء آخر محذوف من المجسم.',
  // Schedules
  'Bar lengths here carry no anchorage and no lap: his Ld table is not transcribed, so a length stops at the support and says so. Weights use his own d squared over 162.2. The row total counts the main bars only; the stirrups are printed with their spacing and their weight is not in the total.': 'أطوال الأسياخ هنا بلا تثبيت وبلا تراكب: جدول \u2068Ld\u2069 لم ينقل بعد، فالطول يتوقف عند الركيزة ويقول ذلك. والأوزان بمعادلة الشيت نفسه، مربع القطر على \u2068162.2\u2069. وإجمالي السطر يحسب الأسياخ الرئيسية فقط؛ الكانات مطبوعة بتباعدها ووزنها ليس في الإجمالي.',
  'The published size does not carry its own demand: at {0} × {1} mm the demand asks for {2} × {3} mm, and the capacity at the published size is {4} kN against a demand of {5} kN at that same size. The row below is a decision, not a result.': 'المقاس المنشور لا يحمل طلبه: عند {0} × {1} مم يطلب الحمل مقاسا {2} × {3} مم، وسعة المقاس المنشور {4} ك.ن مقابل طلب {5} ك.ن عند المقاس نفسه. والسطر التالي قرار، لا نتيجة.',
  'The size settled one grid step up: the damped step came to rest on a size whose own demand asked for the next step, and the loop took that step rather than publishing the size it rested on. What is printed is the size its demand asks for at that size.': 'استقر المقاس درجة شبكة واحدة أعلى: توقفت الخطوة المخمدة على مقاس يطلب طلبه الدرجة التالية، فأخذت الحلقة تلك الدرجة بدل أن تنشر المقاس الذي توقفت عنده. والمطبوع هو المقاس الذي يطلبه الحمل عنده.',
  // Slabs
  'bottom, short': 'سفلي، القصير',
  'Mark': 'العلامة',
  'Bar': 'السيخ',
  'Shape': 'الشكل',
  'Cut': 'طول القص',
  'No.': 'العدد',
  'Weight': 'الوزن',
  'Total': 'الإجمالي',
  'Cut lengths: a bottom bar is the span plus 0.75 Ld at each end, hooked (his Bars!I46); a top bar is span/4 plus 0.15 m past the support axis (his Bars!I42). Ld is his ladder, Bars!L39 and L40: 50 d at fcu 30, 1.3 on a top bar. The plan prints the total of each top mark, which is two strips, one at each support. Total {0} kg over {1} m² is {2} kg/m².': 'أطوال القص: السيخ السفلي يساوي البحر زائد \u20680.75 Ld\u2069 عند كل طرف مع خطاف (شيت الحديد I46)؛ والسيخ العلوي يساوي ربع البحر زائد \u20680.15\u2069 م بعد محور الركيزة (شيت الحديد I42). و\u2068Ld\u2069 من سلم الشيت نفسه، L39 وL40: \u206850 d\u2069 عند \u2068fcu 30\u2069، ومضروب في \u20681.3\u2069 للسيخ العلوي. والمسقط يطبع إجمالي كل علامة علوية، وهي شريحتان، واحدة عند كل ركيزة. الإجمالي {0} كجم على {1} م² أي {2} كجم/م².',

  'top, short': 'علوي، القصير',
  'bottom, long': 'سفلي، الطويل',
  'top, long': 'علوي، الطويل',
  'Every bay here is at most {0} by {1} m, so L/S is {2} at the widest and all {3} panels are two-way. Each one is designed now: thickness from his own solid-slab expression, moments in both directions, steel in both directions, flexure and shear checked. Two routes are shown because they disagree, and the reason is stated on the panel: the code route of Eq 4-82 and Eq 6-8, and the plate coefficient table the workbook itself designs from, which is Table 6-1 of the 2025 print, clause 6-3-1-2, and applies here because the live load is {4} kN/m2 against the 5 kN/m2 limit the clause sets.': 'كل باكية هنا {0} في {1} م على الأكثر، أي L/S = {2} عند الأوسع، وعدد البلاطات {3} كلها باتجاهين. كل بلاطة مصممة الآن: السمك من تعبير الشيت نفسه للبلاطة المصمتة، والعزوم في الاتجاهين، والحديد في الاتجاهين، مع فحص الانحناء والقص. وتعرض طريقتان لأنهما تختلفان، والسبب مكتوب على البلاطة: طريقة الكود بمعادلتي \u20664-82\u2069 و\u20666-8\u2069، وجدول معاملات اللوحة الذي يصمم به الشيت نفسه، وهو جدول \u20686-1\u2069 من مطبوع \u2068203-2025\u2069، بند \u20686-3-1-2-6\u2069، وينطبق هنا لأن الحمل الحي {4} ك.ن/م² مقابل \u20685\u2069 في البند.',
  'load {0} kN/m2, from the Loads screen':
      'الحمل {0} ك.نيوتن/م² من شاشة الأحمال',
  'A panel is designed as a one-way solid slab when its long span is at least twice its short span, which is his workbook\'s own rule, and as a two-way solid slab below it. Ribbed and flat slabs are still named as that type and left undesigned, with the reason, rather than given a number from an engine that does not cover them yet.': 'تصمم البلاطة كبلاطة مصمتة باتجاه واحد عندما يكون بحرها الطويل ضعف بحرها القصير على الأقل، وهي قاعدة الشيت نفسه، وباتجاهين لما دون ذلك. أما البلاطات المعصبة والمسطحة فتسمى بنوعها وتترك بلا تصميم مع ذكر السبب، بدل إعطائها رقما من محرك لا يغطيها بعد.',
  'CODE-VERIFIED: the plate coefficient table is ECP 203-2025 Table 6-1, clause 6-3-1-2, printed page 6-8; the divisors are Eq 6-7a/b/c and the closed forms Eq 6-8. His eleven alpha and beta pairs match the printed table and the divisors match the equations. The clause\'s limit is on the live load, not the factored load: 5 kN/m2 against this model\'s {6}, so every panel is inside it. The code equations give {0} and {1} sagging, the table gives {2} and {3}; the design takes the larger of the two in each direction, so the sagging steel is {4} and {5} mm2/m. The hogging steel comes from the table route alone, because the code route gives no support moment of its own.': 'متحقق من الكود: جدول معاملات اللوحة هو جدول \u20686-1\u2069 من \u2068203-2025 ECP\u2069، بند \u20686-3-1-2-6\u2069، صفحة \u20686-8\u2069 المطبوعة؛ والقواسم هي معادلات \u20686-7a/b/c\u2069 والصيغ المغلقة \u20686-8\u2069. أزواج ألفا وبيتا الأحد عشر في الشيت مطابقة للجدول المطبوع، والقواسم مطابقة للمعادلات. وحد البند على الحمل الحي لا على الحمل المصمم: \u20685\u2069 ك.ن/م² مقابل {6} في هذا الموديل، فكل بلاطة داخلة فيه. معادلات الكود تعطي {0} و{1} سفلي، والجدول يعطي {2} و{3}؛ والتصميم يأخذ الأكبر منهما في كل اتجاه، فيكون حديد السفلي {4} و{5} مم²/م. أما حديد العلوي فيأتي من مسار الجدول وحده، لأن مسار الكود لا يعطي عزما للركيزة من عنده.',
  'one thickness': 'سمك واحد',
  'tap one for its checks': 'اضغط واحدة لعرض فحوصها',
  'Span, short': 'البحر القصير',
  'Span, long': 'البحر الطويل',
  'Thickness required / adopted': 'السمك المطلوب / المستخدم',
  'the share of w the short direction is designed for':
      'نصيب الحمل اللي الاتجاه القصير متصمم عليه',
  'the share of w the long direction is designed for':
      'نصيب الحمل اللي الاتجاه الطويل متصمم عليه',
  'Block sub-slab': 'البلاطة الفرعية للبلوك',
  'Bottom bars': 'أسياخ العصب السفلية',
  'every bar runs the whole span': 'كل الأسياخ بتمشي البحر كله',
  'Support state': 'حالة الاستناد',
  'Top steel at the support': 'الحديد العلوي عند الركيزة',
  'no support moment is designed without it': 'مفيش عزم ركيزة يتصمم من غيرها',
  'a simply supported panel has no support moment':
      'البلاطة المفصلة مالهاش عزم ركيزة',
  'moment coefficient, short direction': 'معامل عزم، الاتجاه القصير',
  'moment coefficient, long direction': 'معامل عزم، الاتجاه الطويل',
  'below one on every printed row': 'أقل من واحد في كل صف مطبوع',
  'exactly one: the whole load on the two directions':
      'بالظبط واحد: الحمل كله على الاتجاهين',
  'beta_p, Eq 4-82': 'βp، Eq 4-82',
  'alpha, beta, Eq 6-8': 'α و β، Eq 6-8',
  'M+ code route, short / long': 'M+ بطريقة الكود، القصير / الطويل',
  'M+ table route, short / long': 'M+ بالجدول، القصير / الطويل',
  'M+ design, short / long': 'M+ للتصميم، القصير / الطويل',
  'M- design, short / long': 'M- للتصميم، القصير / الطويل',
  'Steel, short direction': 'حديد الاتجاه القصير',
  'Steel, long direction': 'حديد الاتجاه الطويل',
  'Bars, short direction': 'الأسياخ، الاتجاه القصير',
  'Bars, long direction': 'الأسياخ، الاتجاه الطويل',
  'Steel weight, provided': 'وزن الحديد المورد',
  'Deflection, L/t rule': 'الترخيم، قاعدة البحر/العمق',
  'Steel weight, required': 'وزن الحديد المطلوب',
  'Type': 'النوع',
  'two-way solid': 'مصمتة باتجاهين',
  'one-way solid': 'مصمتة باتجاه واحد',
  // Shell
  'Home': 'الرئيسية',
  'Projects': 'المشاريع',
  'Tools': 'الأدوات',
  'Settings': 'الإعدادات',
  'About': 'عن التطبيق',
  'Inputs': 'المدخلات',
  'Columns': 'الأعمدة',
  'Beams': 'الكمرات',
  'Slabs': 'البلاطات',
  'Model': 'المجسم',
  'The building in 3D': 'المجسم ثلاثي الأبعاد',
  'Who made it': 'عن التطبيق ومن صنعه',
  'Units and the workbook': 'الوحدات وملف الإكسل',
  'The projects on this phone': 'المشاريع على الموبايل',
  'Every element in one place': 'كل العناصر مجمعة في مكان واحد',
  'N, Q, M and influence lines': 'قوى داخلية وخطوط تأثير',
  'Actions in the frame': 'الأفعال الداخلية في الإطار',
  'Frame loads, per member': 'أحمال الإطار لكل عضو',
  'Benchmark and the survey': 'الروبير والمساحة',
  'The grid from the plot': 'الشبكة من قطعة الأرض',
  'The drawing, on the grid': 'الرسم على الشبكة',
  'Area loads, computed': 'أحمال المساحات، محسوبة',
  'Hollow block, one way': 'بلوك مفرغ، اتجاه واحد',
  'One flight, one-way slab': 'قلبة واحدة، بلاطة باتجاه واحد',
  'Two columns on one base': 'عمودان على قاعدة واحدة',
  'Add project': 'ضيف مشروع',
  '{0} modules · {1} verified': '{0} موديول · {1} متحقق',
  'No project open': 'مفيش مشروع مفتوح',
  '{0} modules': '{0} موديول',
  'Open': 'افتح',
  'Last edited {0}': 'آخر تعديل {0}',
  'Stairs': 'السلالم',
  'The building': 'المبنى',
  // The layout module is named after its own screen, 'Site layout' ->
  // 'توزيع الموقع'. 'المسقط' is already the Plan module's name, and two
  // modules reading the same word in the drawer is a list that cannot be
  // navigated by reading it.
  'Layout': 'توزيع الموقع',
  'drag to turn, pinch to zoom, and the plane cuts the building':
      'اسحب للدوران، وقرّب بإصبعين، والمستوى يقطع المبنى',
  'whole': 'كامل',
  'All floors': 'كل الطوابق',
  'no column fails in this model': 'لا يوجد عمود راسب في هذا المجسم',
  '{0} columns fail and carry their number in the model':
      'الأعمدة الراسبة {0} وتحمل رقمها في المجسم',

  'Loads': 'الأحمال',
  'New project': 'مشروع جديد',

  // Home
  'CURRENT PROJECT': 'المشروع الحالي',
  // The long sentences five screens translate. They were left in English and the
  // audit caught them: every long sentence a screen translates is in here.
  'The moments are the elastic solution for this line: three-moment equation over its own spans, end supports pinned. The section is chosen here by the app from those moments, using his workbook\'s own flexure and shear formulas.': 'العزوم من الحل المرن للخط ده: معادلة العزوم الثلاثة على بحوره، والركائز الطرفية مفصلية. القطاع بيتختار هنا من التطبيق من العزوم دي، بقوانين الانحناء والقص اللي في الشيت بتاعه.',
  'Leave a field as it is and the engine\'s own value stands. Type one and it replaces the engine\'s for this row: the capacities, the steel and the utilisation are recomputed on yours.': 'سيب الخانة زي ما هي والقيمة بتاعة المحرك هي اللي تتحسب. اكتب فيها، وقيمتك تحل مكانها في الصف ده: المقاومة والحديد ونسبة الاستغلال بتتحسب على اللي كتبته.',
  'NOT VERIFIED - DO NOT USE FOR FINAL DESIGN\nwu = {0} kN/m², carried from Loads!C34 and not computed here': 'غير متحقق منه، ما تستخدمهوش في تصميم نهائي\nwu = {0} kN/m²، منقول من Loads!C34 ومش محسوب هنا',
  'The coefficients from the tables: positive 8/10/12, negative 10/12, K_lim = 0.223232 (Loads!C17).': 'المعاملات من الجداول: موجب 8/10/12، سالب 10/12، حد المرونة \u2068K_lim\u2069 = 0.223232 (\u2068Loads!C17\u2069).',
  'Drawn as concrete: a box for every column, a box for every beam, a plate for every floor, all placed by the model\'s own coordinates and levels. The beams are {0} x {1} mm, the deepest section the beam engine sized, line by line, from this model\'s own spans and loads{2}. The columns at {3} mm and the slabs at {4} mm are the sections he set on this screen, and the beam width is his too; only the depth is the engine\'s. Turning the model changes nothing in it.': 'مرسوم كخرسانة: مربع لكل عمود، ومربع لكل كمرة، وبلاطة لكل دور، وكلهم متحطين بإحداثيات الموديل ومناسيبه. الكمرات {0} × {1} مم، أعمق قطاع طلعه محرك الكمرات سطر سطر من بحور الموديل وأحماله{2}. الأعمدة {3} مم والبلاطات {4} مم هي المقاسات اللي حددها على الشاشة، وعرض الكمرة كمان بتاعه؛ العمق وحده هو اللي بيحسبه المحرك. لف الموديل مش بيغير حاجة فيه.',
  'The language and the theme': 'اللغة والمظهر',
  'No project yet': 'لا يوجد مشروع بعد',
  'Untitled project': 'مشروع بدون اسم',
  'This project was started when you opened this screen, with the same numbers the New project form opens on. Rename it in Projects.': 'المشروع ده اتفتح لما فتحت الشاشة دي، بنفس الأرقام اللي شاشة «مشروع جديد» بتفتح عليها. غير اسمه من «المشاريع».',
  'No section is drawn until every input is a positive number: the thickness, fcu, fy and the bar diameter.': 'مفيش قطاع بيترسم غير لما كل قيمة تكون رقم أكبر من صفر: السمك، وfcu، وfy، وقطر السيخ.',
  'NO RESULTS YET': 'لا نتائج بعد',
  'Computed by the app, in the app': 'محسوب داخل التطبيق',
  'Create a project': 'أنشئ مشروعا',
  'MODULES': 'الوحدات',
  'Modules': 'الوحدات',
  'planned': 'مخطط',
  'Dashboard': 'اللوحة',
  'Design': 'التصميم',
  'Quantities': 'الكميات',
  'SETTINGS': 'الإعدادات',
  'units, optional workbook comparison': 'الوحدات، ومقارنة اختيارية بملف إكسل',
  'Drag anywhere to turn it in any direction, including from below and from straight above; pinch or use the wheel to zoom, two fingers to slide it, and Reset puts the camera back': 'اسحب في أي مكان تلفه في أي اتجاه، حتى من تحت ومن فوق بالظبط؛ قرب بإصبعين أو بعجلة الماوس، وحركه بإصبعين، وزرار Reset بيرجع الكاميرا لمكانها',
  'Maximum aggregate size': 'أقصى مقاس للركام',
  'Cover and fire': 'الغطاء والحريق',
  'Areal loads, computed': 'أحمال المساحات، محسوبة',
  'Panel by panel': 'بلاطة ببلاطة',
  'Grid, columns, floors': 'الشبكة والأعمدة والأدوار',
  'Flexure, shear, stirrups': 'انحناء وقص وكانات',
  'Solid, flat, panel tables': 'بلاطات مصمتة ومسطحة وجداول البانل',
  'Axial and biaxial': 'محوري وثنائي المحور',
  'Isolated footings': 'قواعد منفصلة',
  'Caps and anchorage': 'قواعد خازوقية وتثبيت',
  'Steel structures': 'منشآت معدنية',
  'Frames and load cases': 'إطارات وحالات تحميل',
  'PDF and BOQ': 'تقرير وحصر',
  'PDF report for this group': 'تقرير PDF لهذه المجموعة',
  'PDF report for this panel': 'تقرير PDF لهذه البلاطة',
  'PDF report for this panel ({0})': 'تقرير PDF لهذه البلاطة ({0})',
  'PDF report for this beam': 'تقرير PDF لهذه الكمرة',
  'PDF report for the whole floor': 'تقرير PDF للدور كامل',
  'Saved: {0}': 'تم الحفظ: {0}',
  'Could not make the file: {0}': 'تعذر إنشاء الملف: {0}',
  'OWN ENGINE': 'من حساب المحرك',
  'NOT AVAILABLE': 'غير متاح',

  // Settings
  'LANGUAGE AND THEME': 'اللغة والمظهر',
  'What needs attention': 'اللي محتاج انتباه',
  'Nothing needs attention.': 'مفيش حاجة محتاجة انتباه.',
  '{0} things need attention.': '{0} حاجة محتاجة انتباه.',
  'Needs attention': 'محتاج انتباه',
  '{0} checks over their limit': '{0} فحص فوق الحد',
  'nothing on this screen needs attention':
      'مفيش حاجة على الشاشة دي محتاجة انتباه',
  'Language': 'اللغة',
  'Theme': 'المظهر',
  'Dark': 'غامق',
  'Light': 'فاتح',
  'System': 'حسب النظام',
  'COMPARE AGAINST A WORKBOOK': 'المقارنة مع ملف إكسل',
  'ABOUT': 'عن التطبيق',
  'Ownership and authorship': 'حقوق الملكية والتطوير',
  'WORKBOOK': 'ملف إكسل',
  'NONE OPEN': 'لا يوجد ملف',
  'YOUR FILE': 'ملفك',
  'No workbook open': 'لا يوجد ملف إكسل مفتوح',
  'OPEN WORKBOOK': 'افتح ملف إكسل',
  'OPEN A DIFFERENT FILE': 'افتح ملفا آخر',
  'READING THE FILE...': 'جار قراءة الملف...',

  // Projects
  'the inputs you keep, by name': 'المدخلات التي تحفظها، بالاسم',
  'CREATE A PROJECT': 'أنشئ مشروعا',
  'none yet': 'لسه مفيش',
  'NEW PROJECT': 'مشروع جديد',
  'OPEN': 'افتح',
  'RENAME': 'إعادة تسمية',
  'COPY': 'نسخ',
  'DELETE': 'حذف',
  'PROJECTS': 'المشاريع',
  'WHAT IS SAVED': 'ما تم حفظه',
  'SAVE': 'حفظ',
  'KEEP': 'إبقاء',
  'New project name': 'اسم المشروع',

  // New project form
  'A project with no file behind it': 'مشروع بلا ملف خلفه',
  'Project name': 'اسم المشروع',
  'Bays along X, metres': 'البحور في اتجاه X، بالمتر',
  'Bays along Y, metres': 'البحور في اتجاه Y، بالمتر',
  'Floors': 'عدد الأدوار',
  'Storey height, metres': 'ارتفاع الدور، بالمتر',
  'Design load, kN/m²': 'حمل التصميم، ك.نيوتن/م²',
  'Create the project': 'إنشاء المشروع',
  'Saving…': 'جار الحفظ…',

  // Inputs
  'Concrete cover': 'الغطاء الخرساني',
  'FIRE PERIOD': 'مدة مقاومة الحريق',
  'hours': 'ساعة',
  'Prestressed member': 'عنصر سابق الإجهاد',
  'DURABILITY': 'الديمومة',
  'Durability cover': 'غطاء الديمومة',
  'Slab cover': 'غطاء البلاطة',
  'Beam cover': 'غطاء الكمرة',
  'Column cover': 'غطاء العمود',
  'Footing cover': 'غطاء القاعدة',
  'Plaster': 'المحارة',
  'no plaster': 'بدون محارة',
  'cement mortar': 'مونة أسمنتية',
  'lightweight insulating': 'عازل خفيف',
  'WHAT THE TABLES ALSO REQUIRE': 'ما تشترطه الجداول أيضا',
  'Beam continuity': 'استمرارية الكمرة',
  'Beam width': 'عرض الكمرة',
  'Column aggregate': 'ركام العمود',
  'Column least dimension': 'أصغر بعد للعمود',
  'Slab thickness': 'سمك البلاطة',
  'FIRE VERDICT': 'نتيجة فحص الحريق',
  'Fire verdict': 'نتيجة فحص الحريق',
  'Fire period': 'مدة مقاومة الحريق',
  'Durability': 'الديمومة',
  'per element': 'لكل عنصر',
  'simply supported': 'بسيطة',
  'carbonation': 'كربنة',
  'chlorides': 'كلوريدات',
  'seawater': 'مياه بحر',
  'sulphates': 'كبريتات',
  'carbonate': 'جيري',
  'siliceous': 'سيليسي',
  'medium weight': 'متوسط الوزن',

  // Columns
  '{0} × {1}   ·   {2}   ·   {3}': '{0} × {1}   ·   {2}   ·   {3}',
  '{0} bars': '{0} سيخ',
  '{0} spans · {1} storeys': '{0} بحور · {1} أدوار',
  'wu per span: {0}': 'wu لكل بحر: {0}',
  'one line per beam': 'خط لكل كمرة',
  'THE BALANCE': 'الموازنة',
  'Actions': 'الأفعال',
  'Straining actions': 'الأفعال الداخلية في الإطار',
  'FRAME ANALYSIS / ENVELOPE OVER THE LIVE PATTERNS':
      'تحليل إطار / مغلف على حالات التحميل الحي',
  'DIAGRAMS': 'الرسومات',
  'Bending moment': 'عزم الانحناء',
  'Axial force': 'القوة المحورية',
  'max': 'أقصى',
  'The four material cards are computed from these. They start on the values your workbook holds, so nothing has to be entered before they print; change one and this project keeps your number.': 'كروت المواد الأربعة بتتحسب من القيم دي. بتبدأ بالقيم اللي في الشيت بتاعك، فمش محتاج تدخل حاجة قبل ما تطلع؛ وغير أي واحدة وهيتحفظ رقمك في المشروع ده.',
  'min': 'أدنى',
  'EXPORT THE WHOLE SET  ({0} SHEETS)': 'تصدير الطقم كله  ({0} لوحة)',
  '{0} spans · {1} storeys · envelope over {2} runs':
      '{0} بحور · {1} أدوار · مغلف على {2} حالة',
  'The envelope is taken across the frame runs: the dead load on every span, then every live pattern on top of it, solved separately each time, because a pattern changes the joint equilibrium itself and not only one member. A diagram drawn from a single pattern would put no moment in the interior columns.': 'المغلف مأخوذ على حالات الإطار: الحمل الدائم على كل بحر، ثم كل حالة تحميل حي فوقه، ويحل الإطار منفصلا في كل مرة، لأن حالة التحميل تغير اتزان العقدة نفسها وليس كمرة واحدة. والرسم من حالة واحدة لا يضع عزما في الأعمدة الداخلية.',
  'Mx by storey, bottom first: {0} kN·m': 'Mx لكل دور، من الأسفل: {0} kN·m',
  'My by storey, bottom first: {0} kN·m': 'My لكل دور، من الأسفل: {0} kN·m',
  '{0} m² at {1} kN/m²': '{0} م² عند {1} ك.نيوتن/م²',
  'Slab on the frame': 'البلاطة على الإطار',
  '{0} of {1}': '{0} من {1}',
  '{0} vs {1}': '{0} مقابل {1}',
  'The lines add up to the floor exactly: on these panels the trapezoid branch of his Beams!Q is the larger of its two, and that branch divides a panel out exactly.': 'الخطوط تجمع حمل الدور بالضبط: على هذه البلاطات فرع شبه المنحرف في Beams!Q هو الأكبر من الاثنين، وهذا الفرع يقسم البلاطة قسمة تامة.',
  'The lines add up to {0} times the floor, and that is his rule rather than a leak: Beams!Q is the larger of the trapezoid and the r^4 branch, and the r^4 branch is the larger whenever a panel is more than about 1.06 times as long as it is wide. So a panel\'s four edges carry {1} kN against its {2} kN, and the surplus is in the sheet.': 'الخطوط تجمع {0} ضعف حمل الدور، وهذا حكم شيته لا تسريب: Beams!Q هو الأكبر من شبه المنحرف وفرع r^4، وفرع r^4 هو الأكبر كلما زاد طول البلاطة على عرضها عن 1.06 مرة تقريبا. فأضلاع البلاطة الأربعة تحمل {1} ك.ن مقابل {2} ك.ن لها، والزيادة في الشيت.',
  'The floor has {0} kN of factored slab load; the lines apply {1} kN. The difference must be zero, or the slab is not being shared out correctly.': 'الدور فيه {0} kN حمل بلاطة مضروب؛ والخطوط تحمل {1} kN. والفرق يجب أن يكون صفرا، وإلا فالبلاطة لا توزع توزيعا صحيحا.',
  'm': 'م',
  'along X, on grid line {0} m': 'على X، على خط {0} م',
  'along Y, on grid line {0} m': 'على Y، على خط {0} م',
  'slab {0} · self {1} · wall {2} · live {3} kN/m':
      'بلاطة {0} · ذاتي {1} · حائط {2} · حي {3} kN/m',
  'slab {0} (his Q {1}) · self {2} · wall {3} · live {4} kN/m':
      'بلاطة {0} (Q عنده {1}) · ذاتي {2} · حائط {3} · حي {4} kN/m',
  'Every beam line in the model, designed by the app':
      'كل خط كمرات في الموديل، وتصميمه داخل التطبيق',
  'No file is needed for this list. The load is the panel reduction for the slab plus the wall and the beam\'s own weight, both factored; the analysis is a continuous beam over each line\'s own spans. Tap a line for its shear, moment and steel.': 'هذه القائمة لا تحتاج أي ملف. الحمل هو تحميل البلاطة على الكمرة زائد الحائط والوزن الذاتي للكمرة، وكلاهما مضروب في معامله؛ والتحليل كمرة مستمرة على بحور الخط نفسه. اضغط على أي خط لترى القص والعزم والتسليح.',
  'Design load': 'حمل التصميم',
  'The sheet halves it for a group that is not the last: Mx {0}, My {1} kN·m - the design uses the whole moment.':
      'الشيت بينصّف العزم لمجموعة مش الأخيرة: Mx {0}، My {1} كيلو نيوتن.متر — والتصميم بياخد العزم كامل.',
  'spans {0} m · load {1} kN/m · As {2} bottom, {3} top mm²':
      'بحور {0} م  ·  حمل {1} kN/m  ·  As {2}\u00A0سفلي، {3}\u00A0علوي مم²',
  'no section fits the {0} m headroom: the shallowest section that works still leaves {1} m, and the card says so':
      'لا قطاع يناسب ارتفاع {0} م: أقل قطاع يعمل يترك {1} م، والكارت يقول ذلك',
  'shear and the buildable stirrup spacing: flexure alone would have allowed {0} mm':
      'القص وتباعد الكانات القابل للتنفيذ: العزم وحده كان يسمح ب {0} مم',
  'shear: the web was widened from 250 mm to {0} mm rather than making the beam deeper':
      'القص: وسع الجانب من 250 مم إلى {0} مم بدل تعميق الكمرة',
  'shear: carried by {0} legs of T{1} at {2} mm, so the depth did not have to grow for it':
      'القص: يحمله {0} أفرع من T{1} على {2} مم، فلم يحتج العمق أن يزيد له',
  'flexure; the concrete alone carries the shear':
      'العزم؛ والخرسانة وحدها تحمل القص',
  'flexure, with stirrups carrying the excess shear':
      'العزم، والكانات تحمل القص الزائد',
  'X frame, grid {0} m': 'إطار X، خط {0} م',
  // Verdict chips: the words an engineer reads first, kept short.
  'REVIEW': 'مراجعة',
  'DEFINITION': 'تعريف',
  'NUMERIC': 'رقمي',
  'The panel opened out: the top face with its strips above, the bottom mesh below, {0} mm apart. The gap is drawn wider than it is so it can be seen; {0} mm is the real distance. Panel {1} x {2} m, {0} mm thick.': 'البلاطة مفتوحة: الوجه العلوي بشرائحه فوق، وشبكة الحديد السفلي تحت، والمسافة بينهما \u2068{0}\u2069 مم. والفاصل مرسوم أوسع من حقيقته حتى يرى، و\u2068{0}\u2069 مم هي المسافة الحقيقية. البلاطة \u2068{1}\u2069 × \u2068{2}\u2069 م، وسمكها \u2068{0}\u2069 مم.',
  '{0} kg/m², top steel at 0.4': '\u2068{0}\u2069 كجم/م²، والحديد العلوي بنسبة \u20680.4\u2069 من مساحة البلاطة.',
  'REVIEW: his workbook has no rule for a slab top strip. The length used is his own extra-top-bar rule, Bars!I42 (span/4 plus 0.15 m past the support axis); the code clause for how far a slab top bar runs is not stated here.': 'مراجعة: لا توجد في الشيت قاعدة لشريحة الحديد العلوي في البلاطة. والطول المستخدم هو قاعدة الشيت نفسها للسيخ العلوي الإضافي في الكمرات (Bars!I42): ربع البحر زائد \u20680.15\u2069 م بعد محور الركيزة. أما بند الكود الذي يحدد امتداد سيخ البلاطة العلوي فغير مذكور هنا.',
  'Steel weight, his formula': 'وزن الحديد بمعادلة الشيت',
  'Steel to order, from the schedule': 'الحديد المطلوب حسب جدول التفريد',
  'kg/m², top steel at 0.4': 'كجم/م²، والحديد العلوي ب 0.4',
  'INVALID': 'غير صالح',
  'OK': 'سليم',
  'FAIL': 'راسب',
  'BLOCKED': 'موقوف',
  'READY': 'جاهز',
  'NOT VERIFIED': 'غير متحقق',
  'group {0}   ·   {1} m': 'مجموعة {0}   ·   {1} م',
  "The design moment comes from the app's frame analysis: the joint moment the plane frame shares with the column, then the second-order term. His sheet has no such cell, so there is no clause to cite. It takes the edge column as wL squared over 8 and gives an interior column none.": 'عزم التصميم من تحليل الإطار داخل التطبيق: عزم العقدة الذي يقاسمه الإطار المستوي للعمود، ثم حد الرتبة الثانية. ولا توجد هذه الخانة في شيمته، فلا بند يستشهد به. وهي تأخذ عمود الحافة بعزم wL²/8 وتعطي العمود الداخلي لا شيء.',
  'His sheet, comparison only: Mx {0}, My {1} kN·m':
      'شيمته، للمقارنة فقط: Mx {0}، My {1} kN·m',
  'COLUMNS / STOREY GROUPS': 'الأعمدة / مجموعات الأدوار',
  'NOT VERIFIED - DO NOT USE FOR FINAL DESIGN':
      'غير متحقق منه، لا يستخدم في تصميم نهائي',
  'GROUPS': 'المجموعات',
  'DETAIL': 'التفصيل',
  'GOVERNING CHECK': 'الحاكم',
  'HIS SHEET, BUILD374, FROZEN': 'شيت المهندس، build374، نسخة مجمدة',
  'not current': 'غير ساري',
  'Could not save the project: {0}': 'تعذر حفظ المشروع: {0}',
  'His current file, build399': 'ملفه الحالي build399',
  'Cover, our own check: {0} mm against {1} mm required for {2} h ({4}). {3}': 'الغطاء، فحصنا نحن: \u2068{0}\u2069 مم مقابل \u2068{1}\u2069 مم مطلوبة ل \u2068{2}\u2069 ساعة ({4}). {3}',
  'Passes.': 'مطابق.',
  'Fails.': 'غير مطابق.',
  'Status, his own words': 'الحالة بكلامه هو',
  'HIS REFERENCE': 'مرجعه',
  'WHAT IT DECIDED': 'ما قرره',
  'YOUR SECTION AND LOAD': 'قطاعك وحملك',
  'THE DETAIL': 'التفصيل',
  'the width b': 'العرض b',
  'the depth h': 'العمق h',
  'Axial  Pu': 'المحوري Pu',
  'Fire': 'الحريق',

  // Beams
  'PANELS': 'البلاطات',
  'PANELS, THEN THE ONE-WAY DESIGN': 'البلاطات، ثم تصميم الاتجاه الواحد',
  "written to the sheet's cells on run": 'تكتب في خلايا الشيت عند التشغيل',
  'FIXED BY THE SHEET': 'مثبت من الشيت',
  'not an input here': 'ليس مدخلا هنا',
  'saved with the project': 'محفوظة مع المشروع',
  'each with its own cell': 'كل منها بخليته',
  'GEOMETRY': 'الأبعاد',
  'MATERIALS': 'المواد',
  'RESULTS': 'النتائج',
  'SECTION': 'القطاع',
  'Sections': 'القطاعات',
  'Steel provided As': 'الحديد المقدم As',
  'Steel minimum As,min': 'أقل حديد As,min',
  'Steel ratio': 'نسبة الحديد',
  'Stirrup spacing, middle': 'تباعد الكانات، الوسط',
  'Stirrup spacing, ends': 'تباعد الكانات، الأطراف',
  'Confinement length': 'طول الإحاطة',
  'Stirrup count': 'عدد الكانات',
  'Main steel': 'الحديد الرئيسي',
  'Stirrup steel': 'حديد الكانات',
  'Tie cut length, one': 'طول الكانة الواحدة',
  'THE TIE': 'الكانة',
  'LAP': 'تراكب',
  'The first tie sits half an end spacing off the face - {0} mm here - so it is not on the beam soffit where the beam\'s own bars run. The 2025 print we hold gives no explicit dimension for this, so it is a detailing principle (أصل تفصيل), not a cited clause; it changes no quantity, because the zone takes the same number of ties.': 'أول كانة على نصف تباعد الطرف من الوجه — {0} مم هنا — عشان ما تبقاش على وش الكمرة اللي بيعدي فيه حديد الكمرة نفسه. والنسخة المطبوعة اللي عندنا من 2025 مش بتحدد البعد ده صريح، فهو أصل تفصيل مش بند كود، ومش بيغير أي كمية لأن المنطقة بتاخد نفس عدد الكانات.',
  'tie {0} @ {1}/{2}   ·   {3} no.   ·   {4} m':
      'كانة {0} بتباعد {1}/{2}   ·   عدد {3}   ·   {4} م',
  'square': 'مربعة',
  'rectangle': 'مستطيلة',
  'circular': 'دائرية',
  '{0} closed tie, {1} x {2} mm outside, {3} mm cover, hooked on the corner bar.': 'كانة مقفولة {0}، {1} × {2} مم من الخارج، غطاء {3} مم، والقفل ملفوف على سيخ الركن.',
  'closed tie, {0}, hook {1}°': 'كانة مقفولة {0}، الخطاف {1}°',
  '{0} at {1} centres in the middle of the storey and {2} over the confinement length at each end, {3} ties in all, which is the lap zone at the bottom of every storey. The hooks change corner from one tie to the next, so the column is not tied on one face all the way up (أصل تفصيل).': '{0} بتباعد {1} في وسط الدور و{2} على طول الإحاطة عند كل طرف، و{3} كانة في العمود كله، وهو منطقة وصل الحديد في أسفل كل دور. والقفل بيتنقل ركن من كانة للتانية، فمافيش وش عمود مربوط على طول (أصل تفصيل).',
  'Per storey: {0} ties in each end zone at {1} mm, {2} in the middle at {3} mm, so {4} ties a storey; {5} storeys plus the closing tie is {6}, the count above.': 'في الدور الواحد: {0} كانة في كل منطقة تكثيف بتباعد {1} مم، و{2} في الوسط بتباعد {3} مم، أي {4} كانة للدور؛ و{5} أدوار زائد كانة الغلق تساوي {6}، وهو العدد في الجدول فوق.',
  'inner tie, weight only': 'كانة داخلية، وزن فقط',
  'inner ties, {0} per set at 0.6 of the outer':
      'كانات داخلية، {0} في كل طقم، 0.6 من وزن الخارجية',
  'The hook: a closed tie with a 135° bend and a 10Ø straight return, ECP 203-2025 fig. 4-24, page 4-54. His workbook keeps a 75 mm floor on the return as well; it does not bind at the Ø8 tie these columns use, and it is carried so the cut length is his cell\'s number.': 'القفل: كانة مقفولة بزاوية \u2068135°\u2069 وطول رجوع \u206810Ø\u2069، الكود المصري \u2068203-2025\u2069 شكل \u20684-24\u2069 صفحة \u20684-54\u2069. وشيت المهندس يحتفظ بحد أدنى \u206875\u2069 مم للرجوع أيضا، وهو لا يحكم عند كانة \u2068Ø8\u2069 المستخدمة في هذه الأعمدة، ومحمول هنا حتى يكون طول القص هو رقم خانته هو لا رقما آخر.',
  'The net width and depth are the section less two covers, measured on the outside face of the tie. That is a detailing convention (أصل تفصيل), not a code clause: measured on the bar centreline the cut would be 4Ø shorter. Measured outside, a cut length comes out long rather than short, which is the safe direction for a tie that has to close.': 'العرض والعمق الصافي هو القطاع ناقص غطاءين، مقاسا على الوجه الخارجي للكانة. وهذا أصل تفصيل وليس بندا في الكود: لو قيس على محور السيخ لكان القص أقصر بمقدار \u20684Ø\u2069. والمقاس من الخارج يجعل طول القص أطول لا أقصر، وهو الاتجاه الآمن لكانة لازم تقفل.',
  'The spacings and the count are the column engine\'s, from the code\'s spacing limits; this detail does not re-derive them. The cover is the cover cell above, and the fire check against Table 2-28 is the one on this card.': 'التباعدات والعدد من محرك الأعمدة، من حدود التباعد في الكود؛ وهذا التفصيل لا يعيد اشتقاقها. والغطاء هو خانة الغطاء أعلاه، وفحص الحريق على جدول \u20682-28\u2069 هو المكتوب على هذا الكارت.',
  'The inner ties carry no printed length: his workbook counts each one as 0.6 of the outer tie\'s weight rather than as a length of bar, and this table reproduces his number instead of inventing a length that would disagree with his steel total.': 'الكانات الداخلية بلا طول مطبوع: شيت المهندس يحسب كل واحدة \u20680.6\u2069 من وزن الكانة الخارجية، لا كطول سيخ، وهذا الجدول ينقل رقمه بدل اختراع طول يخالف إجمالي حديده.',
  'Concrete': 'الخرسانة',
  'Axial capacity  P cap': 'قدرة المحوري P cap',
  'Bending utilisation  max of the two axes': 'استغلال الانحناء',
  'Analysis and design settled in {0} passes; the moments come from the sections the design adopted, so they are FRESH.': 'التحليل والتصميم استقرا في \u2068{0}\u2069 دورة، والعزوم محسوبة على القطاعات التي اعتمدها التصميم، فهي حديثة.',
  'NOT CONVERGED after {0} passes: the design moved {1} columns in the last pass, so its moments come from sections it no longer uses and the design is refused, not shown with a caveat.': 'لم يستقر بعد \u2068{0}\u2069 دورة: التصميم غير \u2068{1}\u2069 عمودا في الدورة الأخيرة، فعزومه محسوبة على قطاعات لم يعد يستخدمها، ولذلك يرفض التصميم ولا يعرض بملاحظة.',
  'Two methods, two numbers. Neither is the answer to the other.':
      'طريقتان ورقمان، وليس أحدهما جوابا عن الآخر.',
  'This app, frame joint moment: Mx {0}, My {1} kN·m.':
      'هذا التطبيق، عزم الوصلة من الإطار: \u2066Mx {0}, My {1} kN·m.\u2069',
  'His sheet, beam-end moment: Mx {0}, My {1} kN·m.':
      'شيت المهندس، عزم طرف الكمرة: \u2066Mx {0}, My {1} kN·m.\u2069',
  'Difference: Mx {0}, My {1} kN·m. Frame equilibrium designs this app; the beam-end moment is shown as the other method.': 'الفرق: \u2066Mx {0}, My {1} kN·m.\u2069 التطبيق يصمم على اتزان الإطار، وعزم طرف الكمرة معروض كطريقة أخرى.',
  '{0} at {1}': '{0} بمقاس {1}',
  '{0} groups from {1} columns. Sizes over the {2} groups: {3}. Highest bending utilisation {4}. {5} of {6} groups STALE.': '\u2068{0}\u2069 مجموعة من \u2068{1}\u2069 عمودا. المقاسات على \u2068{2}\u2069 مجموعة: {3}. وأعلى استغلال للانحناء \u2068{4}\u2069. و\u2068{5}\u2069 من \u2068{6}\u2069 مجموعة قديمة.',
  'FRESH': 'حديث',
  'STALE': 'قديم',
  'Frame basis: a 2-D frame in the plane of each grid line, gross EI, fixed base, envelope over pattern loading. Interior supports are the soft end of what a 3-D frame would give.': 'أساس الحل: إطار ثنائي الأبعاد في مستوى كل محور، بعزم قصور إجمالي، وقاعدة مثبتة، ومظروف على تحميل متبادل. والدعامات الداخلية هي الطرف الأكثر مرونة مما يعطيه إطار ثلاثي الأبعاد.',
  'Slenderness  lambda': 'النحافة lambda',
  'Joint moment  Mx': 'عزم الوصلة Mx',
  'Joint moment  My': 'عزم الوصلة My',
  'Design moment  Md x': 'عزم التصميم Md x',
  'Design moment  Md y': 'عزم التصميم Md y',
  'M cap sc x': 'M cap sc x',
  'M cap sc y': 'M cap sc y',
  'Utilisation sc': 'استغلال sc',
  'Thickness': 'السمك',
  'Main bar  db': 'السيخ الرئيسي db',
  'Clear cover': 'الغطاء الصافي',
  'Concrete  fcu': 'الخرسانة fcu',
  'Steel  fy': 'الحديد fy',
  'Width': 'العرض',
  'Depth': 'العمق',
  'Span': 'البحر',
  'Load': 'الحمل',
  'Shear': 'القص',
  'Moment': 'العزم',
  'Deflection': 'الترخيم',
  'Rebar': 'التسليح',
  'Section': 'القطاع',
  'Cut at level': 'القطع عند منسوب',
  'Cuts across the plan, from one side.':
      'بيقطع في المسقط الأفقي، من ناحية واحدة.',
  'Takes everything above this level away.': 'بيشيل كل اللي فوق المنسوب ده.',
  'not drawn': 'مش مرسوم',
  'roof off': 'السقف مخفي',
  'cut at': 'قطع على',
  'section at': 'قطاع على',
  'floor {0}': 'دور {0}',
  'The numbers on this screen are the values his file stored, shown with the cell they came from. The bar schedule below is not his: it is the app\'s combined-footing engine\'s, the same design the PDF exports, and every count in it comes from that engine.': 'الأرقام على الشاشة دي هي القيم اللي ملفه خزنها، معروضة بالخلية اللي جت منها. وجدول التسليح اللي تحت مش بتاعه: هو بتاع محرك القواعد المشتركة في التطبيق، نفس التصميم اللي ال PDF بيصدره، وكل عدد فيه جاي من المحرك ده.',
  'Top': 'من أعلى',
  'Front': 'من الأمام',
  'Side': 'من الجانب',
  'Under': 'من أسفل',
  'Reset': 'إعادة',
  'Ground on': 'الأرضية ظاهرة',
  'Ground off': 'الأرضية مخفية',

  // Inputs, the sentences
  'A slab needs 100 mm of thickness up to 2 h and 150 mm at 3 and 4 h ({0}). A period with no transcribed cover row claims no value': 'البلاطة تحتاج سماكة 100 مم حتى ساعتين و150 مم عند 3 و4 ساعات ({0}). والفترة التي لا يوجد لها صف غطاء منقول لا تطالب بقيمة',
  'Prestressed members have their own rows, the lower block of {0} and {1}. Neither is transcribed, so a prestressed member claims no fire verdict here rather than borrowing the reinforced rows': 'العناصر المسبقة الإجهاد لها صفوفها الخاصة، الكتلة السفلى من {0} و{1}. وكلاهما غير منقول، فلا يطالب العنصر المسبق الإجهاد بحكم حريق هنا بدلا من استعارة صفوف المسلحة',
  'Not set. The tables print a range, so the value is the one you read off them; until then no durability verdict is claimed and the fire value is the only requirement shown': 'غير محدد. الجداول تطبع نطاقا، فالقيمة هي ما تقرأه منها؛ وإلى حين ذلك لا يطالب بحكم ديمومة وقيمة الحريق هي الاشتراط الوحيد المعروض',
  'The requirement is the greater of this and the fire value. {0}':
      'الاشتراط هو الأكبر بين هذا وقيمة الحريق. {0}',
  'Code requires {0} mm at {1} h  ·  {2}':
      'الكود يشترط {0} مم عند {1} ساعة  ·  {2}',
  'No fire requirement applies  ·  {0}': 'لا يسري اشتراط حريق  ·  {0}',
  'Plaster adds {0} mm equivalent, so {1} mm against the {2} mm required':
      'المحارة تضيف {0} مم مكافئة، فيصبح {1} مم مقابل {2} مم المطلوبة',
  'Below the required {0} mm, and plaster does not close it. {0} mm is what the code asks for; {1} mm is what you entered.': 'أقل من {0} مم المطلوبة، والمحارة لا تسد الفرق. الكود يطلب {0} مم؛ وأنت أدخلت {1} مم.',
  'Below the {0} mm floor for bond and durability.':
      'أقل من الحد الأدنى {0} مم للتماسك والديمومة.',
  '{0} durability: not set. {1} to {2} print {3} {4}. Until the value is read off the table no durability verdict is claimed': 'ديمومة {0}: غير محددة. {1} إلى {2} تطبع {3} {4}. وإلى أن تقرأ القيمة من الجدول لا يطالب بحكم ديمومة',
  'computed for this row · the sheet\'s own numbers cover {0} of {1} rows':
      'محسوب للصف ده · أرقام الشيت نفسها بتغطي {0} من {1} صف',
  // The footing's moment, and where it came from: the frame's first-storey
  // moment for that column, printed beside the field he types in.
  'REVIEW · the frame gives this column Mx {0} / My {1} kNm at the first storey. The moment in use is below it: {2} (in use / frame).': 'مراجعة · الإطار بيدي العمود ده عزم Mx {0} / My {1} كيلو نيوتن.متر عند الدور الأول. والعزم المستخدم أقل منه: {2} (المستخدم / الإطار).',
  'the frame gives this column Mx {0} / My {1} kNm at the first storey, and that is the moment in use.': 'الإطار بيدي العمود ده عزم Mx {0} / My {1} كيلو نيوتن.متر عند الدور الأول، وهو العزم المستخدم.',
  'No beam line can be designed yet, so there is no check to show. The list tab says what each line is missing.': 'مفيش خط كمرة يمكن تصميمه لسه، فمفيش فحص يتعرض. تبويب القائمة بيقول كل خط ناقصه إيه.',
  'The governing line is the one that opens': 'الخط الحاكم هو اللي بيفتح',
  'The screens that work a number out. The design of each member is on its own module.':
      'الشاشات اللي بتطلع رقم. تصميم كل عنصر في وحدته.',
  '{0} tools. Nothing else moved: every screen is still one tap from the home page.': '{0} أداة. ومفيش حاجة تانية اتغيرت: كل شاشة لسه بعيدة ضغطة واحدة من الصفحة الرئيسية.',
  // The space frame's refusal for a model that carries no gravity load. Key is
  // the engine's constant kFrameNoLoadRefusal, character for character.
  'The frame has no gravity load: the project holds no design load for its lines, so there is nothing to analyse. A frame solved without it answers a question nobody asked.': 'الإطار مفيهوش حمل جاذبية: المشروع مفيهوش حمل تصميم لخطوطه، فمفيش حاجة تتحلل. إطار بيتحل من غير الحمل ده بيجاوب على سؤال محدش سأله.',
  // The column engine's refusal for a seismic project with no seismic case.
  // The key is the engine's constant kSeismicCaseRefusal, character for
  // character: a key that drifts is a sentence that prints in English on an
  // Arabic screen and nobody notices until a user does.
  'The project is seismic and the seismic case has not been computed for the frame, so the column is not designed on gravity alone: the seismic moment is what a column in a swaying building is designed for.': 'المشروع زلزالي وحالة الزلازل مش محسوبة للإطار، فالعمود مش هيتصمم على الجاذبية وحدها: عزم الزلازل هو اللي بيتصمم عليه العمود في مبنى بيتحرك أفقيا.',
  '{0} durability {1} mm ({2}, {3} to {4}: {5}) against fire {6} mm, so {7} governs at {8} mm': 'ديمومة {0} {1} مم ({2}، {3} إلى {4}: {5}) مقابل الحريق {6} مم، فيحكم {7} عند {8} مم',
  'fire period {0} h': 'مدة مقاومة الحريق {0} ساعة',
  'width at least {0} mm': 'عرض لا يقل عن {0} مم',

  // Inputs, remaining
  'yes': 'نعم',
  'no': 'لا',
  'continuous': 'مستمرة',
  'his entry, {0}': 'مدخله، {0}',
  'tables 2-1 to 2-3': 'جداول ⁦2-1⁩ إلى ⁦2-3⁩',
  'no fire table applies to a footing': 'لا يسري جدول حريق على القاعدة',
  '{0} aggregate asks for at least {1} mm at 2 h':
      'ركام {0} يشترط أصغر بعد لا يقل عن {1} مم عند ساعتين',
  'No {0} thickness row is transcribed for this period':
      'لا يوجد صف سماكة منقول من {0} لهذه الفترة',
  '{0} mm is the least thickness at {1} h ({2})':
      '{0} مم هي أقل سماكة عند {1} ساعة ({2})',
  'Your number stays your number. Under each field is the cover the code asks for at {0} hours, from the table named beside it, measured to the outside of the links. A plaster layer counts as additional equivalent cover at 0.6 of its thickness for cement mortar, capped at 25 mm for lightweight insulating plaster, which is the note on p 2-41 to 2-42. The app never raises a cover for you: a check that would only pass at a higher cover is reported, not repaired.': 'رقمك يبقى رقمك. تحت كل حقل الغطاء الذي يطلبه الكود عند {0} ساعة، من الجدول المسمى بجانبه، مقيسا إلى الخارج من الكانات. وتحسب طبقة المحارة غطاء مكافئا إضافيا بمقدار 0.6 من سمكها لمونة الأسمنت، بحد أقصى 25 مم لطبقة العزل الخفيفة، وهي الملاحظة في ص 2-41 إلى 2-42. والتطبيق لا يرفع غطاء عنك أبدا: الفحص الذي لا ينجح إلا بغطاء أعلى يبلغ عنه ولا يصلح.',

  'What the tables also require': 'ما تشترطه الجداول أيضا',
  'durability': 'الديمومة',
  'fire': 'الحريق',
  '{0}: prestressed member. The reinforced rows do not apply: its fire rows are the lower block of {1} and {2}, neither of which is transcribed, so no fire verdict is claimed': '{0}: عنصر مسبق الإجهاد. صفوف المسلحة لا تسري: صفوف حريقه هي الكتلة السفلى من {1} و{2}، وكلاهما غير منقول، فلا يطالب بحكم حريق',
  '{0} {1} mm: no fire row is transcribed at {2} h, so no fire verdict is claimed ({3})': '{0} {1} مم: لا يوجد صف حريق منقول عند {2} ساعة، فلا يطالب بحكم حريق ({3})',
  '{0} {1} mm: no fire requirement applies, and no fire verdict is claimed':
      '{0} {1} مم: لا يسري اشتراط حريق، ولا يطالب بحكم حريق',
  '{0} {1} mm meets the {2} mm required at 2 h on plain cover ({3})':
      '{0} {1} مم يفي ب{2} مم المطلوبة عند ساعتين بغطاء عادي ({3})',
  '{0} {1} mm is below the {2} mm required at 2 h, and closes only through plaster: {3} mm of {4} adds {5} mm, so {6} mm equivalent against {2} mm ({7})': '{0} {1} مم أقل من {2} مم المطلوبة عند ساعتين، ولا تسد إلا بالمحارة: {3} مم من {4} تضيف {5} مم، فيصبح {6} مم مكافئة مقابل {2} مم ({7})',
  '{0} {1} mm is below the {2} mm required at 2 h, and plaster does not close it: {3} mm equivalent against {2} mm ({4})': '{0} {1} مم أقل من {2} مم المطلوبة عند ساعتين، والمحارة لا تسد الفرق: {3} مم مكافئة مقابل {2} مم ({4})',

  // Columns
  'tap a row': 'اضغط صفا',
  '{0} GROUPS': 'المجموعات: {0}',
  'The list opens on the governing row: the group with the higher of its two utilisations.':
      'القائمة تبدأ بالصف الحاكم: المجموعة الأعلى في أحد استغلاليها.',
  'WHAT DROVE IT': 'ما حكم عليه',
  'his row, cell by cell': 'صفه، خانة بخانة',
  'build374, printed': 'build374، كما هو مطبوع',
  'As provided': 'الحديد المقدم',
  'Governing (derived)': 'الحاكم (مشتق)',
  'Axial utilisation  Pd / P cap': 'استغلال المحوري  Pd / P cap',
  'Status, as printed: {0}': 'الحالة كما هي مطبوعة: {0}',
  "Moments, his M'x then the app's Mx: Mx {0} then {1}, My {2} then {3} kN·m":
      "العزوم، M'x عنده ثم Mx عند التطبيق: Mx {0} ثم {1}، My {2} ثم {3} kN·m",
  'His row for the same column and group, as his file prints it. The codes line up because both number the grid the same way, so this is the same column and the difference is the method. His sheet has no frame in it: on the solid-slab system it takes the edge column moment as the beam\'s simple-span wL squared over 8 straight through, and gives an interior column none at all, so this interior column\'s design moment is its minimum-eccentricity floor. This card takes the joint moment the plane frame shares with the column. Two methods, not two frames disagreeing.': 'صفه لنفس العمود والمجموعة، كما يطبعه ملفه. الأكواد تتطابق لأن كليهما يرقم الشبكة بالطريقة نفسها، فهذا هو العمود نفسه والفرق في الطريقة. ولا يوجد في شيمته إطار: في نظام البلاطات المصمتة يأخذ عزم عمود الحافة كعزم بحر بسيط wL²/8 مباشرة، ولا يعطي العمود الداخلي شيئا، فعزم التصميم لهذا العمود الداخلي هو حد اللامركزية الأدنى. وهذه البطاقة تأخذ عزم العقدة الذي يقاسمه الإطار المستوي للعمود. طريقتان، لا إطاران متناقضان.',
  'OVER 1.0': 'أعلى من 1.0',
  'UNDER 1.0': 'أقل من 1.0',
  'the steel provided As': 'الحديد المقدم  As',
  'the least steel As,min': 'الحديد الأدنى  As,min',
  'Section did not settle: the sizing iteration oscillated between two sizes on this group, and the larger of the two was taken. That is a guard, not a converged answer, and it is said here rather than hidden.': 'القطاع لم يستقر: تكرار التحجيم تذبذب بين مقاسين في هذه المجموعة، وأخذ الأكبر منهما. هذا تحوط لا جواب متقارب، ويقال هنا بدلا من إخفائه.',
  'Section raised to the group above: this group sized smaller on its own load and was lifted to the size of the group above it, because a column is not detailed smaller than the one over it.': 'رفع القطاع إلى المجموعة الأعلى: هذه المجموعة حجمت أصغر على حملها وحدها فرفعت إلى مقاس المجموعة التي فوقها، لأن العمود لا يفصل أصغر من الذي فوقه.',
  'Axial is the magnified load Pd over the axial capacity, which is the ratio his sheet prints; Pd carries the slenderness amplification, so Pu over the capacity would read lower and wrong. Bending is the larger of Mx over Mcap x and My over Mcap y, not a biaxial interaction surface, and it is not presented as one.': 'المحوري هو الحمل المضخم Pd على قدرة المحوري، وهو النسبة التي تطبعها شيمته؛ وPd يحمل تضخيم النحافة، فلو قسم Pu على القدرة لقرأ أقل وخطأ. والانحناء هو الأكبر بين Mx على Mcap x وMy على Mcap y، وليس سطح تفاعل ثنائي المحاور، ولا يعرض كذلك.',
  '{0} · group {1}': '{0} · مجموعة {1}',
  "Pu is the beam line's own support reaction at this column, the largest any load pattern puts there, times the beam's reaction correction factor. The joint moments below are the 3D frame's - one space frame for the whole building - and it is what says how each joint shares.": 'Pu هو رد فعل إسناد خط الكمرة عند هذا العمود، أكبر ما يضعه أي نمط أحمال هناك، مضروبا في معامل تصحيح رد الفعل للكمرة. وعزوم العقدة أدناه من الإطار ثلاثي الأبعاد، إطار فراغي واحد للمبنى كله، وهو ما يحدد كيف تتقاسم كل عقدة.',
  'The design moment is the larger of the minimum-eccentricity floor, max(max(0.05 b, 20) x Pd / 1000), and the joint moment plus the second-order term. The steel and the capacity checks use it, not the joint moment above.': 'عزم التصميم هو الأكبر بين حد اللامركزية الأدنى، max(max(0.05 b, 20) x Pd / 1000)، وعزم العقدة مضافا إليه حد الرتبة الثانية. والحديد وفحوص القدرة تستخدمه، لا عزم العقدة أعلاه.',

  // Home and slabs words
  'Analysis': 'التحليل',
  // Bar schedules: one table for every element.
  'Bar schedules': 'جدول تسليح',
  'Every element the app designs has its own schedule here, in the same six columns: mark, bar, shape, cut length, number, weight. Every count comes from that element\'s own engine, and every length from the rule printed under its table.': 'لكل عنصر يصممه التطبيق جدول تسليح هنا، بنفس الأعمدة الستة: العلامة، والسيخ، والشكل، وطول القص، والعدد، والوزن. كل عدد من محرك العنصر نفسه، وكل طول من القاعدة المكتوبة تحت جدوله.',
  'A row that prints no number is a row the app cannot count yet, and it says why where the number would be. None of these lengths carries an anchorage or a lap that the app has not transcribed, and no count is typed in anywhere: each one is the element\'s own engine\'s.': 'الصف الذي لا يطبع رقما هو صف لا يستطيع التطبيق حصره بعد، ويقول السبب في موضع الرقم. ولا طول من هذه الأطوال يحمل ربطا أو تراكبا لم ينقله التطبيق، ولا عدد مكتوب يدويا: كل عدد من محرك العنصر نفسه.',

  'Schedules': 'جداول التسليح',
  'Bars': 'الحديد',
  'A schedule per element': 'جدول لكل عنصر',
  'Bars, every element': 'حديد كل عنصر',
  'Counting the bars of every element...': 'جاري حصر حديد كل عنصر...',
  'Elements': 'العناصر',
  'Bars counted': 'أسياخ محسوبة',
  'Not counted': 'غير محسوبة',
  'Steel in these rows': 'وزن الحديد في هذه الصفوف',
  'per panel, {0} × {1} m, {2} mm thick': 'لكل بلاطة، {0} × {1} م، سمك {2} مم',
  'per span, {0} m, on line {1}': 'لكل بحر، {0} م، على محور {1}',
  'per column, {0} × {1} mm, {2} m of height':
      'لكل عمود، {0} × {1} مم، ارتفاع {2} م',
  'per footing, {0} × {1} × {2} m': 'لكل قاعدة، {0} × {1} × {2} م',
  'per cap, {0} × {1} × {2} m, {3} piles':
      'لكل قاعدة خوازيق، {0} × {1} × {2} م، {3} خوازيق',
  'Slab': 'بلاطة',
  'Beam': 'كمرة',
  'Column': 'عمود',
  'Footing': 'قاعدة',
  'Combined footing': 'قاعدة مشتركة',
  'wall': 'حائط',
  'stair': 'سلم',
  'one-way slab panel': 'بلاطة باتجاه واحد',
  'main': 'الحديد الرئيسي',
  'links': 'كانات',
  'dowels': 'أسياخ الربط',
  'bottom': 'سفلي',
  'top over the support': 'علوي عند الركيزة',
  'bottom, B direction': 'سفلي، اتجاه B',
  'bottom, L direction': 'سفلي، اتجاه L',
  'bottom, across the cap': 'سفلي، عرض القاعدة',
  'top mesh': 'شبكة علوية',
  'all bars': 'كل الأسياخ',
  'Total {0} kg over {1} m² is {2} kg/m².':
      'الإجمالي {0} كجم على {1} م² أي {2} كجم/م².',
  'Footings': 'القواعد',
  'Not built yet': 'لم يبن بعد',
  'Not in either': 'ليس في أي منهما',
  'Not designed': 'غير مصمم',
  'NOT BUILT YET': 'لم يبن بعد',
  'NOT IN EITHER': 'ليس في أي منهما',
  'No bar call': 'لا يوجد تسليح محدد',
  'Sample input': 'مدخلات عيّنة',
  'NOT DESIGNED': 'غير مصمم',
  'NO BAR CALL': 'لا يوجد تسليح محدد',
  'SAMPLE INPUT': 'مدخلات عيّنة',
  'At the code L_d the same bar needs {0} mm at eta 1.30 and has {1}: short {2} mm, so it needs a hook the app has not detailed: REVIEW.': 'بطول التماسك في الكود يحتاج نفس السيخ \u2068{0}\u2069 مم عند \u2068η 1.30\u2069 والمتاح \u2068{1}\u2069: ناقص \u2068{2}\u2069 مم، فهو يحتاج خطافا لم يفصله التطبيق: مراجعة.',
  'At the code L_d the same bar needs {0} mm at eta 1.30 and has {1}, so it clears it.': 'بطول التماسك في الكود يحتاج نفس السيخ \u2068{0}\u2069 مم عند \u2068η 1.30\u2069 والمتاح \u2068{1}\u2069، فهو يجتازه.',
  'the app has no stair design, so there is no bar to count; his workbook designs stairs on tab 29 «السلالم Stairs», a real design sheet that cites 6-2-1-1-1, 6-2-1-2 and 6-2-1-3 (pages 6-3 to 6-7) and returns a verdict, so this is a gap in the app, not a feature the product never had': 'التطبيق ليس عنده تصميم سلالم، فلا يوجد سيخ يعد؛ وشيته يصمم السلالم على تبويب \u206829\u2069 «السلالم Stairs»، ورقة تصميم حقيقية تستشهد ب \u20686-2-1-1-1\u2069 و\u20686-2-1-2\u2069 و\u20686-2-1-3\u2069 (ص \u20686-3\u2069 إلى \u20686-7\u2069) وتخرج حكما، فهذه ثغرة في التطبيق لا خاصية لم تكن في المنتج',
  'A stair module would need four things the app does not have: the flight geometry, the loads, the design itself, and the bar layout rules.': 'موديول السلالم يحتاج أربعة أشياء ليست في التطبيق: هندسة القلبة، والأحمال، والتصميم نفسه، وقواعد توزيع الحديد.',
  'A row that prints no number says which of these it is, in the label it carries:': 'السطر الذي لا يطبع رقما يقول أي واحد من هؤلاء هو، في العلامة التي يحملها:',
  'the app has no design for that element yet, and the row names the workbook tab where his does design it': 'التطبيق ليس عنده تصميم لهذا العنصر بعد، والسطر يسمي ورقة الشيت التي يصممها عليها هو',
  'neither product designs it, so there is no gap to close':
      'لا أحد من المنتجين يصممه، فلا توجد ثغرة تغلق',
  'the element is designed, but its engine chooses no bar for that steel':
      'العنصر مصمم، لكن محركه لا يختار حديدا لهذا التسليح',
  'the element is designed from a sample or a default input, not from this building':
      'العنصر مصمم من مدخل عيّنة أو مدخل افتراضي، لا من هذا المبنى',
  'None of these lengths carries an anchorage or a lap the app has not transcribed, and no count is typed in anywhere: each one comes from the element\'s own engine.': 'ولا طول من هذه الأطوال يحمل تثبيتا أو تراكبا لم ينقله التطبيق، ولا عدد مكتوب بيد في أي مكان: كل واحد منها يأتي من محرك العنصر نفسه.',
  'Link length: two sides each way inside a {0} mm cover, plus a 10 d hook at each end, the same rule the column engine uses for its stirrups.': 'طول الكانة: ضلعان في كل اتجاه داخل غطاء \u2068{0}\u2069 مم، زائد خطاف \u206810 d\u2069 في كل نهاية، وهي القاعدة نفسها التي يستخدمها محرك الأعمدة لكاناته.',
  'The count is one column of this group: {0} bars on one face and {1} on the other, {2} in all.': 'العدد لعمود واحد من هذه المجموعة: \u2068{0}\u2069 سيخ على وجه و\u2068{1}\u2069 على الوجه الآخر، \u2068{2}\u2069 إجمالا.',
  'the engine sizes the top mesh by area only, {0} mm²/m, and chooses no bar and no spacing for it, so there is no count here': 'المحرك يقدر شبكة العلو بالمساحة فقط، \u2068{0}\u2069 مم²/م، ولا يختار لها سيخا ولا مسافة، فلا يوجد عدد هنا',
  'the engine sizes the transverse steel by area only, {0} mm²/m, and chooses no bar and no spacing, so there is no count here': 'المحرك يقدر الحديد العرضي بالمساحة فقط، \u2068{0}\u2069 مم²/م، ولا يختار سيخا ولا مسافة، فلا يوجد عدد هنا',
  'blocked on the wall chooser: it is being changed to a 125 mm floor with the diameter chosen from the area, so a bar call printed here today would change under it. The engine gives the steel each face ({0} mm²) and chooses no diameter and no spacing.': 'موقوف على منتقي الحوائط: يجري تغييره إلى حد أدنى \u2068125\u2069 مم مع اختيار القطر من المساحة، فأي نداء حديد يطبع هنا اليوم سيتغير تحته. والمحرك يعطي الحديد لكل وجه (\u2068{0}\u2069 مم²) ولا يختار قطرا ولا مسافة.',
  'The cap\'s bottom bars are counted in one direction only: the engine sizes one direction, and a second direction would be a number this file invented.': 'حديد القاع محسوب في اتجاه واحد فقط: المحرك يصمم اتجاها واحدا، واتجاه ثان سيكون رقما من تأليف هذا الملف.',
  'The top marks are two strips, one at each support the bars serve, so the count of a top row is the strip count times two.': 'حديد العلو شريحتان، واحدة عند كل ركيزة يخدمها الحديد، فعدد سطر العلو ضعف عدد الشرائح.',
  'This cap is the app\'s sample input, not a cap in the building: the app has no pile-cap geometry from the model yet, so these bars are the engine\'s answer for that sample and do not pass for the building\'s own.': 'هذه القاعدة مدخل عيّنة داخل التطبيق، لا قاعدة في المبنى: التطبيق ليس عنده هندسة قاعدة خازوقية من الموديل بعد، فهذا الحديد جواب المحرك عن تلك العيّنة ولا يصلح أن يمر كأنه حديد المبنى.',
  'neither product designs a tank: his workbook has no tank design sheet at all, only an isolated calculator inside tab 23 «\u2068\u2068Engineering Formula Library\u2069\u2069» whose own header says it reads from and feeds nothing (tab 26 «\u2068Chart\u2069» displays it and tab 16 «القطاعات \u2068Sections\u2069» draws it). There is nothing to schedule in either product, and no number is invented for it': 'لا أحد من المنتجين يصمم خزانا: شيت المستخدم ليس فيه ورقة تصميم خزان أصلا، بل حاسبة منفصلة داخل تبويب \u206823\u2069 «\u2068\u2068Engineering Formula Library\u2069\u2069» ورأسها نفسه يقول إنها تقرأ من غيرها ولا تغذي شيئا (تبويب \u206826\u2069 «\u2068Chart\u2069» يعرضها وتبويب \u206816\u2069 «القطاعات \u2068Sections\u2069» يرسمها). فلا شيء يجدول في أي من المنتجين، ولا يؤلف له رقم.',
  'the wall design produced no steel area, so there is nothing to count; the row is blocked on the wall chooser as well': 'تصميم الحافة لم ينتج مساحة حديد، فلا يوجد ما يعد؛ والسطر موقوف على منتقي الحوائط كذلك',
  'the app has no hollow-block slab design yet, so there is nothing to count; his workbook designs it on tab 6 «البلاطات \u2068Slabs\u2069», one of the four slab systems it branches on, so this is a gap in the app, not a feature the product never had': 'التطبيق ليس عنده تصميم بلاطة هولوك بلوك بعد، فلا يوجد ما يعد؛ وشيته يصممها على تبويب \u20686\u2069 «البلاطات \u2068Slabs\u2069»، وهي واحدة من أربعة أنظمة بلاطات يتفرع عليها، فهذه ثغرة في التطبيق لا خاصية لم تكن في المنتج',
  'the app has no waffle slab design yet, so there is nothing to count; his workbook designs it on tab 6 «البلاطات \u2068Slabs\u2069», one of the four slab systems it branches on, so this is a gap in the app, not a feature the product never had': 'التطبيق ليس عنده تصميم بلاطة وافل بعد، فلا يوجد ما يعد؛ وشيته يصممها على تبويب \u20686\u2069 «البلاطات \u2068Slabs\u2069»، وهي واحدة من أربعة أنظمة بلاطات يتفرع عليها، فهذه ثغرة في التطبيق لا خاصية لم تكن في المنتج',
  'the app has no slab panel design yet for this panel, so there is nothing to count; his workbook designs slab systems on {0}, so this is a gap in the app': 'التطبيق ليس عنده تصميم بلاطة لهذه اللوحة بعد، فلا يوجد ما يعد؛ وشيته يصمم أنظمة البلاطات على {0}، فهذه ثغرة في التطبيق',
  'Pile cap': 'قاعدة خازوقية',
  'Deflection, total': 'الترخيم، الكلي',
  'Deflection, after the finishes': 'الترخيم، بعد التشطيبات',
  'Deflection, instantaneous (dead + live)': 'الترخيم، اللحظي (ميت + حي)',
  'Thickness route': 'طريق السماكة',
  'Pu not computed: the loads are not entered': 'Pu مش محسوب: الأحمال مش مدخلة',
  'Two methods: the beam\'s end moment at this support is not computed, so only the frame solve is shown':
      'طريقتين: عزم نهاية الكمرة عند الركيزة دي مش محسوب، فمعروض حل الفريم بس',
  'No column of this suggestion can be shown yet: the model carries no column at that position':
      'مفيش عمود من الاقتراح ده يظهر لسه: الموديل مافيهوش عمود في الموضع ده',
  'Eq 4-82, its five conditions standing':
      'معادلة 4-82 وشروطها الخمسة كلها متحققة',
  'the span/depth ratio of 6-2-1-3-2, because a condition of Eq 4-82 does not hold':
      'نسبة البحر/العمق في 6-2-1-3-2، لأن شرط من شروط معادلة 4-82 مش متحقق',
  'The other route': 'الطريق التاني',
  'the span/depth ratio would have given {0} mm, and Eq 4-82 governs here':
      'نسبة البحر/العمق كانت هتدي {0} مم، ومعادلة 4-82 هي الحاكمة هنا',
  'Eq 4-82 would have given {0} mm, and it cannot stand here; the ratio governs':
      'معادلة 4-82 كانت هتدي {0} مم، ومش قادرة تقف هنا؛ فالنسبة هي الحاكمة',
  'not computed: the sustained share of the live load is the designer\'s, and it is not entered':
      'مش محسوب: الجزء الدائم من الحمل الحي بيحدده المصمم، ومش مدخل',
  'PARTIAL · deflection not computed': 'جزئي · الترخيم مش محسوب',
  'Deflection, live instantaneous': 'الترخيم، الحي اللحظي',
  'not computed: a value the calculation needs is not entered':
      'مش محسوب: قيمة محتاجها الحساب مش مدخلة',
  'the cap this design stands on': 'القاعدة اللي التصميم واقف عليها',
  'Length × width × depth': 'الطول × العرض × العمق',
  'Pile capacity': 'قدرة الخازوق',
  'Bottom bar': 'سيخ القاع',
  'the cap, its steel and its loads': 'القاعدة، حديدها وأحمالها',
  'Bottom steel, both directions': 'حديد القاع في الاتجاهين',
  'Steel provided per metre': 'الحديد المقدم لكل متر',
  'Pile load, ultimate': 'حمل الخازوق، الأقصى',
  'Anchorage': 'التماسك',
  'The cap screen, its card and its checks': 'شاشة القاعدة، كرتها وفحوصاتها',
  'Pile caps designed': 'قواعد خازوقية مصممة',
  'STRUT AND TIE': 'الشديلة',
  'ANCHORAGE': 'الربط',
  'the cap is not designed: f_cu and f_y are the project\'s grades and neither is entered':
      'القاعدة مش متصممة: f_cu وf_y هما درجات المشروع ومفيش ولا واحد منهم مدخل',
  'the cap: its plan and its bars': 'القاعدة: مسقطها وحديدها',
  'Punching: {0} governs, {1} N/mm² against 4-46-a {2} and 4-46-b {3}.': 'الاختراق: \u2068{0}\u2069 هو الحاكم، \u2068{1}\u2069 نيوتن/مم² مقابل \u20684-46-a\u2069 \u2068{2}\u2069 و\u20684-46-b\u2069 \u2068{3}\u2069.',
  '{0} mm, set by {1}; punching would have needed {2}, one-way shear {3} and flexure {4}.': 'السماكة \u2068{0}\u2069 مم، حددها {1}؛ والاختراق كان يحتاج \u2068{2}\u2069، والقص باتجاه واحد \u2068{3}\u2069، والانحناء \u2068{4}\u2069.',
  'The steel is the minimum, {0} mm² each way; bending asked for less.': 'الحديد هو الحد الأدنى، \u2068{0}\u2069 مم² في كل اتجاه؛ والانحناء طلب أقل.',
  'The steel comes from bending: {0} mm² in B and {1} in L, against the minimum {2}.': 'الحديد من الانحناء: \u2068{0}\u2069 مم² في اتجاه \u2068B\u2069 و\u2068{1}\u2069 في اتجاه \u2068L\u2069، مقابل الحد الأدنى \u2068{2}\u2069.',
  'Anchorage: the engine needs {0} mm and has {1} mm, so the bottom bars are straight.': 'التثبيت: المحرك يحتاج \u2068{0}\u2069 مم والمتاح \u2068{1}\u2069 مم، فحديد القاع مستقيم.',
  'Clear spacing {0} mm between the bottom bars; crack width {1} against {2}.': 'الفراغ الصافي \u2068{0}\u2069 مم بين حديد القاع؛ وعرض الشرخ \u2068{1}\u2069 مقابل \u2068{2}\u2069.',
  'A row that prints no number says why where the number would be, and which of three things it is: NOT DESIGNED means the app has no design for that element yet (the row names the workbook tab where his does design it, unless neither product does); NO BAR CALL means the element is designed but its engine chooses no bar for that steel; SAMPLE INPUT means the element is designed from a sample or a default input rather than from this building. None of these lengths carries an anchorage or a lap the app has not transcribed, and no count is typed in anywhere: each one is the element\'s own engine\'s.': 'السطر الذي لا يطبع رقما يقول السبب مكان الرقم، ويقول أي واحد من ثلاثة هو: «غير مصمم» يعني أن التطبيق ليس عنده تصميم لهذا العنصر بعد (والسطر يسمي ورقة الشيت التي يصممها عليها هو، إلا إذا لم يكن أي من المنتجين يصممها)؛ «لا نداء حديد» يعني أن العنصر مصمم لكن محركه لا يختار حديدا لهذا التسليح؛ «مدخلات عيّنة» يعني أن العنصر مصمم من مدخل عيّنة أو مدخل افتراضي لا من هذا المبنى. ولا طول من هذه الأطوال يحمل تثبيتا أو تراكبا لم ينقله التطبيق، ولا عدد مكتوب بيد في أي مكان: كل واحد منها من محرك العنصر نفسه.',
  'Reports': 'التقارير',
  'Steel': 'الحديد',
  'Thickness  t': 'السمك  t',

  // Frame loads
  'Frame loads': 'أحمال الإطار',
  'LOAD CALCULATION / THE FRAME IS FED BY THIS':
      'حساب الأحمال / الإطار يغذى من هنا',
  'Heaviest joint': 'أثقل عقدة',
  'factored': 'مضروب في معاملات',
  'Total factored on the grid': 'إجمالي الأحمال المضروبة على الشبكة',
  'beam lines': 'خط كمرة',
  'WHAT THE LOADS ARE': 'ما هي الأحمال',
  'dead and live apart, then combined': 'الدائم والحي منفصلين ثم مجتمعين',
  'THE COMBINATION': 'التركيبة',
  'as shown': 'كما هي معروضة',
  'Dead': 'الدائم',
  'Live': 'الحي',
  'wu = {0} × dead + {1} × live': 'wu = {0} × ميت + {1} × حي',
  'THE LINES': 'الخطوط',
  'each load on its own line': 'كل حمل في سطر',
  'THE FRAME': 'الإطار',
  'X frame on grid line {0} m': 'إطار X على خط {0} م',
  'loads drawn on the beams': 'الأحمال مرسومة على الكمرات',
  'Slab self weight': 'وزن البلاطة الذاتي',
  'Finishes and services': 'التشطيبات والخدمات',
  'Live load': 'الحمل الحي',
  'Wall on an exterior line': 'الحائط على خط خارجي',
  'Dead factor': 'معامل الدائم',
  'Live factor': 'معامل الحي',
  'The frame analysis is fed by these numbers: every beam line carries its slab by its own tributary width, its own weight and the wall where there is one, and the live load separately. Each field above is editable and every edit re-runs the calculation and the frame with it.': 'تحليل الإطار يغذى من هذه الأرقام: كل خط كمرة يحمل بلاطته بعرض تجميعه الخاص، ووزنه الذاتي، والحائط حيث يوجد، والحمل الحي منفصلا. وكل حقل أعلاه قابل للتعديل وكل تعديل يعيد حساب الأحمال والإطار معها.',

  // Punching
  'Punching': 'الاختراق',
  'SHEAR': 'القص',
  'EXACT': 'الدقيق',
  'his sheet, C270 to C274': 'الشيت، من C270 إلى C274',
  'interior': 'داخلي',
  'edge': 'طرفي',
  'corner': 'ركني',
  'CRITICAL PERIMETER AND CAPACITY, EQ 4-46':
      'المحيط الحرج والسعة، معادلة \u20684-46\u2069',
  'MOMENT TRANSFER, SIMPLIFIED, EQ 6-25':
      'نقل العزم، المبسطة، معادلة \u20686-25\u2069',
  'EXACT METHOD, EQS 6-20 TO 6-23':
      'الطريقة الدقيقة، المعادلات \u20686-20\u2069 إلى \u20686-23\u2069',
  'interior only': 'داخلي فقط',
  'The exact method of 6-2-5-6 has its own tab, and it is the one that decides on an interior column.': 'الطريقة الدقيقة للبند \u20686-2-5-6\u2069 لها تبويبها، وهي التي تحكم في العمود الداخلي.',
  'The pairing of Eq 6-25 with the Eq 4-46 capacity is a REVIEW on his own page, not a pass here. Nothing on this screen transfers a moment for an edge or corner column.': 'ربط معادلة \u20686-25\u2069 بسعة \u20684-46\u2069 مراجعة على صفحة الشيت نفسه، لا نجاح هنا. ولا شيء في هذه الشاشة ينقل عزما لعمود طرفي أو ركني.',
  'The block stays blank on an edge or corner column, which is where his sheet leaves it.':
      'الكتلة تبقى فارغة في العمود الطرفي أو الركني، وهكذا يتركها الشيت.',
  'M is blank, so there is nothing to compare: the sheet refuses to pass this row.':
      'العزم \u2068M\u2069 فارغ، فلا شيء يقارن: الشيت يرفض تمرير هذا السطر.',

  // Wall editor
  'Add a wall': 'أضف حائطا',
  'Add your first wall': 'أضف أول حائط',
  'Edit the wall': 'عدل الحائط',
  'Save the wall': 'احفظ الحائط',
  'Delete': 'احذف',
  'Edit': 'عدل',
  'Add': 'أضف',
  'NO WALLS': 'لا حوائط',
  'bracing': 'التدعيم',
  'rho': 'نسبة التسليح',
  'A blank field stays blank. The engine prints REVIEW for it, and never reads it as a zero.':
      'الحقل الفارغ يبقى فارغا. المحرك يطبع عليه مراجعة، ولا يقرأه صفرا أبدا.',
  'Field': 'الحقل',
  'Unit': 'الوحدة',
  'Cell': 'الخلية',
  'This project holds no walls. Add one, and it is designed by the same engine the demo rows used.': 'هذا المشروع بلا حوائط. أضف حائطا، وسيصممه المحرك نفسه الذي صمم به السطور التجريبية.',

  // Language sweep: the strings these screens already asked tr() for and the
  // dictionary did not yet carry. A missing key falls back to English, so an
  // untranslated line was visible on a render but invisible in the diff.
  'Frame analysis': 'تحليل الإطار',
  'column moment at a joint, top {0} kNm, base {1} kNm':
      'عزم العمود عند العقدة، أعلى {0} ك.ن.م، وأسفل {1} ك.ن.م',
  'beam end moment, worst {0} kNm': 'عزم نهاية الكمرة، الأقصى {0} ك.نيوتن·م',
  'column axial, worst {0} kN': 'المحوري في العمود، الأقصى {0} ك.نيوتن',
  'the same joint in the 3D frame: top {0} kNm, base {1} kNm, against the plane frame\'s {2} kNm': 'نفس الوصلة في الإطار ثلاثي الأبعاد: أعلى {0} ك.ن.م، أسفل {1} ك.ن.م، مقابل {2} ك.ن.م في الإطار المستوي',
  'The shear and side-steel checks, as his sheet states them':
      'فحوص القص وحديد الجانب كما يذكرها الشيت',
  'DESIGN': 'التصميم',
  'BARS': 'الأسياخ',
  'The name was not changed: {0}': 'الاسم ما اتغيرش: {0}',
  'another project already uses this name': 'في مشروع تاني بنفس الاسم',
  'The cap is designed here, from these numbers. No workbook is opened: '
          'the engine is the calculation and this table is the input.':
      'الهامة بتتحسب هنا، من الأرقام دي. مفيش ملف بيتفتح: المحرك هو الحساب والجدول ده هو المدخل.',
  'The footing is designed here, from these numbers. No workbook is opened: '
          'the engine is the calculation and this table is the input.':
      'القاعدة بتتحسب هنا، من الأرقام دي. مفيش ملف بيتفتح: المحرك هو الحساب والجدول ده هو المدخل.',
  'Same numbers as {0}. That is one project saved twice, from '
          'a rename that wrote a second file. Keep the one you went '
          'on editing and delete the other.':
      'نفس أرقام {0}. يعني مشروع واحد محفوظ مرتين، من إعادة تسمية كتبت ملفا تانيا. سيب اللي كنت شغال عليه وامسح التاني.',
  'Q max against Q allowable. The allowable is a geotechnical input.':
      'أقصى حمل على الخازوق مقابل الحمل المسموح. المسموح مدخل جيوتقني.',
  'Section at {0} mm from the cap edge; the cap is square so both axes give the same figure.': 'القطاع على {0} مم من حرف الهامة؛ الهامة مربعة فال اتجاهين بيدوا نفس الرقم.',
  'cl 7-3-3-1 floor against the clear spacing provided, and the spacing clears it. No code maximum applies; the crack check holds the upper side.': 'حد ⁦7-3-3-1⁩ للتباعد الصافي، والتباعد عداه. مفيش حد أقصى في الكود؛ فحص الشروخ هو اللي بيمسك الناحية التانية.',
  'The tightest number on this cap, and what decides the bar size. The margin to the limit is what is left above it.': 'أضيق رقم في الهامة، وهو اللي بيحدد قطر السيخ. الهامش فوق الحد هو اللي فاضل.',
  'Bar lengths stop at the support: anchorage and lap are not added, because his Ld table is not transcribed yet. They are not guessed.': 'أطوال الأسياخ تتوقف عند الركيزة: التثبيت والتراكب غير مضافين، لأن جدول Ld لم ينقل بعد. وليست مخمنة.',
  'Bar lengths stop at the support. The anchorage the code asks is checked on every row against 4-2-5-3 item أ on printed 4-54, and a row that falls short says how far the bar must run past the face. The cut length itself is not lengthened here.': 'أطوال الأسياخ تتوقف عند الركيزة. والتثبيت الذي يطلبه الكود متحقق منه في كل سطر أمام البند \u20684-2-5-3\u2069 فقرة أ في الصفحة المطبوعة \u20684-54\u2069، والسطر الذي يقصر يقول كم يجب أن يمتد السيخ بعد الوجه. أما طول القص نفسه فلا يطول هنا.',
  'The moments are the elastic solution for this line: three-moment equation over its own spans, end supports pinned. The section is chosen here by the app from those moments, using his workbook\\\'s own flexure and shear formulas.': 'العزوم هي الحل المرن لهذا الخط: معادلة الثلاث عزوم على بحوره، والركائز الطرفية مفصلية. والمقطع يختاره التطبيق من هذه العزوم بمعادلات الشيت نفسه للانحناء والقp.',
  'No file is needed for this list. The load is the panel reduction for the slab plus the ': 'هذه القائمة لا تحتاج ملفا. الحمل هو تخفيض البلاطة للبلاطة زائد ما يضيفه كل خط كمرة من وزنه وحمله.',
  'Every group is REVIEW for one reason, and it is the cover, not the section: ': 'كل مجموعة مراجعة لسبب واحد، وهو الغطاء لا المقطع: {0} مم مقدمة مقابل {1} مم يطلبها جدول ⁦2-28⁩ عند {2} ساعة. وحساب كل مقطع سليم؛ والغطاء أقل.',
  '{0} groups': 'المجموعات {0}',
  'Published size  b × h': 'المقاس المنشور  b × h',
  'Demand at that size  Pd': 'الطلب عند هذا المقاس  Pd',
  'Capacity at that size  P cap': 'القدرة عند هذا المقاس  P cap',
  'Leave a field as it is and the engine\\\'s own value stands. Type one and it replaces the engine\\\'s for this row: the capacities, the steel and the utilisation are recomputed on yours.': 'اترك الحقل كما هو فيسري رقم المحرك. وإذا كتبت فيه حلا محله في هذا السطر: السعات والحديد والاستغلال تحسب على رقمك.',
  'STRAIN-COMPATIBILITY CROSS-CHECK  NOT VERIFIED':
      'تحقق توافق الانفعالات: غير متحقق منه',
  'The app has no combined-footing calculation of its own. Every number on this screen is a value his file stored, shown with the cell it came from, and nothing here was worked out by the app.': 'التطبيق لا يملك حساب قاعدة مشتركة خاصا به. كل رقم في هذه الشاشة قيمة خزنها ملفه، معروضة مع الخلية التي جاءت منها، ولا شيء هنا حسبه التطبيق.',
  'C4 his status, B5 his verdict line, exactly as his sheet writes them':
      'C4 حالته، وB5 سطر حكمه، كما يكتبهما الشيت حرفيا',
  'The list opens on the footing with the highest utilisation of its bearing pressure against the allowable.':
      'القائمة تفتح على القاعدة الأعلى استغلالا لضغط التربة مقابل المسموح.',
  'LOADS': 'الأحمال',
  'The floor has {0} kN of factored slab load; the lines apply {1} kN. The difference must be zero, ': 'حمل البلاطة المضروب على الدور {0} ك.ن، والخطوط تطبق {1} ك.ن. والفرق يجب أن يكون صفرا، فهو إما حساب خاطئ أو حمل غير موزع.',
  'The frame analysis is fed by these numbers: every beam line carries its slab by its own ': 'تحليل الإطار يغذى من هذه الأرقام: كل خط كمرة يحمل بلاطته بعرض تجميعه الخاص، ووزنه الذاتي، والحائط حيث يوجد، والحمل الحي منفصلا. وكل حقل أعلاه قابل للتعديل، وكل تعديل يعيد حساب الأحمال والإطار معها.',
  'Reset to the values his file used': 'أعد القيم التي استخدمها ملفه',
  'These are his building\\\'s own numbers: three bays of 5 m one way and two of 6 m the other, five floors, 3.1 m storeys, and the areal load the Loads screen computes. They are a starting point, not a claim about your building. Change any of them.': 'هذه أرقام مبناه هو: ثلاث بواكي 5 م في اتجاه وباكيتين 6 م في الآخر، وخمسة أدوار، وارتفاع دور 3.1 م، والحمل المساحي الذي تحسبه شاشة الأحمال. وهي نقطة بداية لا حكم على مبناك. غير أي منها.',
  'Nothing here is sent anywhere and no workbook is read. The project is a JSON file in the app\\\'s own folder, named after the project.': 'لا شيء هنا يرسل إلى أي مكان ولا يقرأ أي ملف إكسل. المشروع ملف JSON في مجلد التطبيق نفسه، باسم المشروع.',
  'Tap an intersection to take a column off, tap it again to put it back.':
      'اضغط تقاطعا لتزيل عمودا، واضغطه مرة أخرى لتعيده.',
  'Storey height': 'ارتفاع الدور',
  'NEW': 'جديد',
  'No projects yet': 'لا مشاريع بعد',
  'A project keeps the numbers you type for each module. Make one, then every screen you edit is saved into it.': 'المشروع يحفظ الأرقام التي تكتبها لكل وحدة. أنشئ مشروعا، فكل شاشة تعدلها تحفظ فيه.',
  'saved on an older model: its numbers came from an engine that has changed':
      'محفوظ على نموذج أقدم: أرقامه من محرك تغير',
  'A design changes. If a project kept the numbers that came out of an older run, the screen would show a result the current inputs no longer produce. Keeping only the inputs means what you see is always what the engines say now.': 'التصميم يتغير. ولو احتفظ المشروع بأرقام خرجت من تشغيل أقدم، لعرضت الشاشة نتيجة لا تنتجها المدخلات الحالية. والاحتفاظ بالمدخلات وحدها يعني أن ما تراه هو ما يقوله المحرك الآن.',
  'INPUTS': 'المدخلات',
  'The set is saved, but the share sheet did not open':
      'تم حفظ المجموعة، لكن نافذة المشاركة لم تفتح',
  'Close': 'إغلاق',
  'The set could not be made': 'تعذر إنشاء المجموعة',
  '{0} LINES': 'الخطوط {0}',
  'one row per member': 'سطر لكل عضو',
  'top': 'علوي',
  'stirrups end / max': 'الكانات الطرفية / الأقصى',
  'steel kg': 'الحديد كجم',
  'Ld bottom / top': 'Ld سفلي / علوي',
  'ld, code': 'ld من الكود',
  'needs ld + 0.30d': 'يحتاج ld + 0.30d',
  'has alpha(Mu/Qu)+la': 'لديه alpha(Mu/Qu)+la',
  'cl 4-2-5-3-1': 'cl 4-2-5-3-1',
  'TOTALS': 'الإجماليات',
  'Main bars': 'الأسياخ الرئيسية',
  'Stirrups': 'الكانات',
  'not in the total': 'ليس في الإجمالي',
  'printed with their spacing on each row': 'مطبوعة بتباعدها في كل سطر',
  'Slab marks': 'علامات البلاطات',
  '{0} marks on the schedule page, one line each':
      '{0} علامة في صفحة الجدول، سطر لكل واحدة',
  'The app designs on its own and needs no file. Opening a workbook here is optional and is for checking only: his sheet\\\'s stored values are shown beside the app\\\'s numbers so a difference can be seen. Nothing on any design screen reads from it.': 'التطبيق يصمم بنفسه ولا يحتاج ملفا. وفتح ملف إكسل هنا اختياري وللمراجعة فقط: القيم المخزنة في شيت الشيت تعرض بجانب أرقام التطبيق حتى يرى الفرق. ولا شيء في أي شاشة تصميم يقرأ منه.',
  'REVIEW: his workbook has no rule for a slab top strip. The length used is his own ':
      'مراجعة: لا قاعدة في شيت الشيت لشريط علوي للبلاطة. والطول المستخدم هو',
  'The panel opened out: the top face with its strips above, the bottom mesh below, {0} mm ':
      'البلاطة مفتوحة: الوجه العلوي وشرائطه أعلاه، وشبكة السفلية أسفله، {0} مم',
  'Spacing is not calculated on this screen, so the drawing shows the bars without one.':
      'التباعد غير محسوب في هذه الشاشة، فالرسم يظهر الأسياخ بلا تباعد.',
  'written to the sheet\\\'s cells on run': 'مكتوب في خلايا الشيت عند التشغيل',
  'These three drive the cover table and are carried from the workbook as they stand, not chosen on this screen.': 'هذه الثلاثة تحكم جدول الغطاء ومنقولة من الشيت كما هي، ولا تختار في هذه الشاشة.',
  'Panel table': 'جدول البلاطات',
  'Name': 'الاسم',
  'Walls': 'الحوائط',
  'qU': 'قوة القص',
  'Exposure class': 'فئة التعرض',
  'Fire rating': 'مقاومة الحريق',
  '1 to 4, table 4-13 p.4-72': 'من 1 إلى 4، جدول ⁦4-13⁩ p.4-72',
  'minutes, table 2-29 p.2-41': 'بالدقائق، جدول ⁦2-29⁩ ص.2-41',
  'Support case': 'حالة الاستناد',
  'More than one horizontal support': 'أكثر من دعامة أفقية',
  'A single support wall': 'حائط بدعامة واحدة',
  'Lf1': 'Lf1',
  'Lf2': 'Lf2',
  'the clear distance from the single support to the free edge of the wall':
      'المسافة الصافية من الدعامة الواحدة إلى الحافة الحرة للحائط',
  'the clear distance between horizontal supports':
      'المسافة الصافية بين الدعامات الأفقية',
  'choose the support case first: the distance means a different thing in each':
      'اختر حالة الاستناد الأول: المسافة معناها مختلف في كل حالة',

  'Design guide: the fifteen wall steps, each with its clause and its page':
      'دليل التصميم: خطوات الحائط الخمسة عشر، كل خطوة ببندها وصفحتها',
  '{0} WALLS': 'الحوائط {0}',
  '{0} walls': '{0} حوائط',
  'no state': 'بلا حالة',
  'WALL {0}': 'حائط {0}',
  'CAPACITY, EQ 6-56': 'القدرة، معادلة \u20686-56\u2069',
  'MOMENT ROUTE, 6-4-2 TO 6-4-6':
      'مسار العزم، من \u20686-4-2\u2069 إلى \u20686-4-6\u2069',
  'clears, nothing to print': 'يجتاز، فلا شيء يطبع',
  '{0} BUILT / {1}': '{0} مبني / {1}',
  'This file has changed since the app last read it. Open it again to read the new version.': 'تغير هذا الملف منذ آخر قراءة للتطبيق. افتحه مرة أخرى لقراءة النسخة الجديدة.',
  'The file is saved, but the share sheet did not open':
      'تم حفظ الملف، لكن نافذة المشاركة لم تفتح',
  'The report could not be made': 'تعذر إنشاء التقرير',
  'PDF report for this page': 'تقرير PDF لهذه الصفحة',

  // Language sweep, second batch: the headers, tab words and field labels the
  // screens pass to widgets that now translate at the point they draw.
  'AREAL LOADS / ECP 203': 'أحمال المساحات / الكود 203',
  'AS HIS FILE': 'كما في ملفه',
  'EDITED': 'معدل',
  'DESIGN LOAD, AS HIS FILE HAS IT': 'حمل التصميم كما في ملفه',
  'DESIGN LOAD, WITH YOUR EDITS': 'حمل التصميم بتعديلاتك',
  'your edits': 'تعديلاتك',
  'his file\'s values': 'قيم ملفه',
  'PUNCHING / ECP 203-2025': 'الاختراق / الكود 203-2025',
  'PILE CAP / THE SHEET SAMPLE CAP': 'قاعدة خازوقية / نموذج الشيت',
  'CHECKS': 'الفحوص',
  'DRAWING': 'الرسم',
  'The line is the frame solved at every position of a unit load, on the grade and the sections entered so far. The loads do not enter it: that is what an influence line is for.': 'الخط ده الإطار محلول عند كل موضع لحمل وحدة، على الرتبة والقطاعات اللي اتكتبت لحد دلوقتي. والأحمال مش داخلة فيه: ده معنى خط التأثير.',
  'The line is the frame solved at every position of a unit load, so the axes are drawn and the ordinates are em dashes until the concrete grade fcu is entered - the grade is what gives the frame its stiffness. The loads do not enter it.': 'الخط ده الإطار محلول عند كل موضع لحمل وحدة، فالمحاور مرسومة والرتب شرطات لحد ما رتبة الخرسانة fcu تتكتب — الرتبة هي اللي بتدي الإطار جساءته. والأحمال مش داخلة فيه.',
  'This number is what {0} compares, and what the schedule counts the column stirrups from: leave it empty and that row has no number.': 'الرقم ده هو اللي \u2068{0}\u2069 بيقارن بيه، وهو اللي الجدول بيعدّ بيه كانات العمود: لو سيبته فاضي، الصف هناك يبقى من غير عدد.',
  'the column stirrup spacing is not entered: it is the «Column stirrup spacing» field on the inputs stage, and 6-8-2-2-3 (أ) is the clause that compares it': 'تباعد كانات العمود مش مدخل: هو حقل «تباعد كانات العمود» في شاشة المدخلات، والبند \u20686-8-2-2-3\u2069 (أ) هو اللي بيقارن بيه.',
  'FR-B1 is cut straight, and a straight end through this joint does not develop L_d: the joint offers {0} mm against {1} mm. A hook would add its own tail and bend to this cut, and this page does not compute that addition rather than guess it.': 'FR-B1 مقصوص مستقيم. والنهاية المستقيمة في الوصلة دي مش بتطوّر الطول المطلوب Ld. الوصلة بتدّي {0} مم مقابل {1} مم. والسنّارة بتضيف ذيلها وانحناءها على الطول ده، والصفحة دي مش بتحسب الإضافة دي بدل ما تخمّنها.',
  'How each cut is built: the beam runs over the span and into both joints, so its length is the span plus the column depth less two covers. The column runs from the base cover to the beam soffit and on through the joint to the underside of the top bars. A link is the perimeter inside the cover, plus two hook tails of 10 d - never under 75 mm - plus the two bends the table on printed 4-52 gives at that diameter. The terms under the marks are in metres, the same unit as the cut column, in the order they are added.': 'من أين جاء كل طول: الكمرة ماشية على البحر وداخلة الوصلتين، فطولها البحر زائد عمق العمود ناقص غطاءين. والعمود من غطاء القاعدة لوش الكمرة السفلي وبيكمل في الوصلة لحد تحت حديد الكمرة العلوي. والكانة محيطها من جوه الغطاء، زائد ذيلين 10Ø — مش أقل من 75 مم — زائد الانحناءتين اللي جدول 4-52 بيديهم عند القطر ده. والحدود اللي تحت العلامة بالمتر، نفس وحدة عمود القص، بترتيب جمعها.',
  'THE BARS, CUT AND COUNTED': 'الحديد، مقصوص ومعدود',
  'Portal frame': 'إطار جاسئ',
  'one bay, one storey, both joints': 'باكية واحدة، دور واحد، الوصلتان',
  'beam top, over the span and through both joints':
      'الكمرة علوي، على البحر وداخل الوصلتين',
  'beam bottom, over the span and through both joints':
      'الكمرة سفلي، على البحر وداخل الوصلتين',
  'beam stirrups, at the end spacing': 'كانات الكمرة، على تباعد الطرف',
  'beam stirrups': 'كانات الكمرة',
  'column main, base to the underside of the beam top bars':
      'العمود رئيسي، من القاعدة لتحت حديد الكمرة العلوي',
  'column stirrups, over the storey': 'كانات العمود، على ارتفاع الدور',
  'column stirrups': 'كانات العمود',
  'joint hoops, inside the beam depth': 'كانات الوصلة، داخل عمق الكمرة',
  'the engine returns no stirrup spacing for this beam, so there is no count to print':
      'المحرك مبيرجعش تباعد كانات للكمرة دي، فمفيش عدد يتطبع',
  'the column stirrup spacing is not entered on this screen, so the column is tied at no spacing this page can cut to': 'تباعد كانات العمود مش مدخل على الشاشة، فالعمود متمربوطش بتباعد الصفحة دي تقدر تقص عليه',
  'Anchorage is not added to a length here: a bar ends where its joint ends, and the drawing above says whether that length develops L_d.': 'التثبيت مش مضاف على أي طول هنا: السيخ بينتهي عند نهاية وصلته، والرسمة فوق بتقول الطول ده بيطوّر Ld ولا لأ.',
  'One row per call the engine made. The cut lengths are written out term by term under the table: a length a man cannot check is a length he cuts wrong forty times.': 'صف لكل قرار خده المحرك. وأطوال القص مكتوبة تحت الجدول بحدودها واحد واحد: الطول اللي الراجل مش قادر يراجعه هو الطول اللي بيقصه غلط أربعين مرة.',
  'THE FRAME, SOLVED': 'حل الإطار',
  'Anchorage the joint offers': 'طول التثبيت المتاح في الوصلة',
  'CAP': 'القاعدة',
  'REINFORCEMENT': 'التسليح',
  'CHECKS PASS': 'الفحوص ناجحة',
  'WITHIN LIMIT': 'داخل الحد',
  'OVER LIMIT': 'تجاوز الحد',
  'NOT COMPUTED': 'غير محسوب',
  'NOT APPLICABLE': 'لا يسري',
  // The CheckVerdict enum carries its own Arabic pair, but the screens that
  // print a verdict through tr() read the English side, and this entry was
  // missing while the enum's Arabic sat unused. A reader on the Arabic sheet
  // saw "NOT CHECKED BY THE ENGINE" in English on a row that is the app's
  // own gap, which is the one row that must not be hard to read.
  'NOT CHECKED BY THE ENGINE': 'المحرك مابيفحصه',
  'CODE SILENT': 'الكود ساكت',
  // CheckEvidence carries the same three words the verification rows print,
  // and none of them had a dictionary entry: the row's evidence column read
  // CODE / CALCULATION / LABORATORY in English on the Arabic sheet.
  'CODE': 'كود',
  // The schedule page prints its notes as values, so a note is a key like
  // any other: the slab panel's refusal was the one sentence the Arabic
  // page could still print in English.
  'REVIEW | slab panel: crack width not checked. Exposure section is not set (Table 4-11 of cl. 4-3-2-2); the mildest section is not assumed':
      'مراجعة | بلاطة: عرض الشرخ مش متحقق. قطاع التعرض مش متحدد (جدول ٤-١١ من بند ٤-٣-٢-٢)؛ وأخف قطاع مش مفترض.',
  'CALCULATION': 'حساب',
  'LABORATORY': 'معمل',
  'SCHEDULES / BARS': 'الجداول / الأسياخ',
  'SCHEDULE': 'الجدول',
  'PLAN': 'المسقط',
  'ELEMENTS': 'العناصر',
  '3D': 'ثلاثي الأبعاد',
  'GRID / COLUMNS / TRIBUTARY': 'الشبكة / الأعمدة / المساحة المحملة',
  'THE RECTANGLE': 'المستطيل',
  'THE GRID': 'الشبكة',
  'spans in metres': 'البحور بالمتر',
  'X spans': 'بحور X',
  'Y spans': 'بحور Y',
  'MARK THE STAIR': 'علّم السلم',
  'TAP A BAY FOR THE STAIR': 'اضغط باكية للسلم',
  'LOCAL': 'محلي',
  '{0} COLUMNS': 'الأعمدة {0}',
  '{0} FOOTINGS': 'القواعد {0}',
  '{0} CHECKS': 'الفحوص {0}',
  '{0} storeys': '{0} أدوار',
  'Pu {0} kN   ·   q {1} / {2} kPa': 'Pu {0} ك.ن   ·   q {1} / {2} ك.ب',
  'load {0} kN   ·   reactions {1} kN   ·   out of balance {2} kN':
      'الحمل {0} ك.ن   ·   ردود الفعل {1} ك.ن   ·   الفرق {2} ك.ن',
  'Concrete unit weight': 'وزن المتر المكعب للخرسانة',
  'Floor finishes': 'تشطيبات الأرضيات',
  'Soffit plaster': 'محارة السقف',
  'Partitions': 'قواطيع',
  'Extra dead': 'دائم إضافي',
  'Roof finishes': 'تشطيبات السطح',
  'Live load, floor': 'الحمل الحي، الأدوار',
  'Live load, roof': 'الحمل الحي، السطح',
  'Dead load factor': 'معامل الحمل الدائم',
  'Live load factor': 'معامل الحمل الحي',
  'Bars, counts, weights': 'أسياخ وأعداد وأوزان',
  'Critical perimeter, both methods': 'المحيط الحرج، الطريقتان',
  'Shear walls, both routes': 'حوائط القص، المساران',
  'The frame, line by line': 'الإطار، عضوا بعضو',
  'The set, as one PDF': 'المجموعة في ملف واحد',
  'FOOTINGS': 'القواعد',
  'FOOTINGS / ISOLATED': 'القواعد / المنفصلة',
  'FOOTINGS / COMBINED': 'القواعد / المشتركة',
  'VERDICT': 'الحكم',
  'cell C4, as the sheet writes it': 'الخلية C4 كما يكتبها الشيت',
  'The sheet returned no verdict for this design.':
      'لم يرجع الشيت حكما على هذا التصميم.',
  'WALLS / ECP 203-2025': 'الحوائط / الكود 203-2025',
  'PASS on both routes; wall code/model not otherwise verified':
      'ناجح في المسارين؛ ونموذج الكود للحائط غير متحقق منه بغير ذلك',
  'MAKE THE FULL SET': 'أنشئ المجموعة كاملة',
  'Making the set…': 'جار إنشاء المجموعة…',
  'PILE CAPACITY': 'قدرة الخازوق',
  'ONE-WAY SHEAR': 'قص باتجاه واحد',
  'FLEXURE X': 'انحناء x',
  'FLEXURE Y': 'انحناء y',
  'PUNCHING AT PILE': 'اختراق عند الخازوق',
  'PUNCHING AT COLUMN': 'اختراق عند العمود',
  'CLEAR SPACING': 'التباعد الصافي',
  'CRACK WIDTH': 'اتساع الشرخ',
  'demand against capacity': 'الطلب مقابل القدرة',
  'beam end moment': 'عزم نهاية الكمرة',
  'Six storeys': 'ستة أدوار',
  'PASS': 'ناجح',
  'CLEAN': 'سليم',
  'EMPTY': 'فارغ',

  // Language sweep, third batch: sentences that were built by interpolation
  // or carried a quoted word, keyed by the string as it comes out at runtime.
  'One plane frame per grid line, solved storey by storey for that line\'s own load. The column moment at a joint is the share the frame gives it, not the beam\'s full hogging. The frames are in-plane and carry gravity only: no lateral load, no diaphragm and no bracing between parallel lines, so a column moment here is a gravity moment and nothing else.': 'إطار مستو لكل خط شبكة، يحل دورا بدور لحمل ذلك الخط وحده. وعزم العمود عند العقدة هو نصيب الإطار منه، لا عزم الكمرة السالب كاملا. والإطارات في المستوى وتحمل رأسيا فقط: لا حمل جانبي ولا بلاطة تعمل كحجاب ولا تقييد بين الخطوط المتوازية، فعزم العمود هنا عزم رأسي ولا شيء غيره.',
  'Q max against Q allowable, his C71. The allowable is a geotechnical input.':
      'Q max مقابل Q المسموح، خليته C71. والمسموح مدخل جيوتقني.',
  'Section at {0} mm from the cap edge, his C112 against C120; the cap is square so both axes give the same figure.': 'المقطع على {0} مم من حافة الكاب، خليته C112 مقابل C120؛ والكاب مربع فالاتجاهان يعطيان الرقم نفسه.',
  'The tightest number on the sheet, his C189. This is what decides the bar size.':
      'أضيق رقم في الشيت، خليته C189. وهو الذي يحدد قطر السيخ.',
  'cl 7-3-3-1 floor against the clear spacing provided, his C270. No code maximum applies; the crack check holds the upper side.': 'حد البند 7-3-3-1 مقابل التباعد الصافي المنفذ، خليته C270. ولا حد أقصى من الكود يسري؛ وفحص الشرخ يحكم الحد الأعلى.',
  'b_o {0} mm, {1} piles deducted, his C81 against C88.':
      'b_o {0} مم، مخصوما منها {1} خازوق، خليته C81 مقابل C88.',
  'b_o π(φ + d) = {0} mm, his C96 against C100.':
      'b_o π(φ + d) = {0} مم، خليته C96 مقابل C100.',
  'As {0} mm², his C137, against Mu,max of Table 4-1.':
      'As {0} مم²، خليته C137، مقابل Mu,max من جدول 4-1.',
  'As {0} mm², his C138.': 'As {0} مم²، خليته C138.',
  'Nothing here is sent anywhere and no workbook is read. The project is a JSON file in the app\'s own folder, named after the project.': 'لا شيء هنا يرسل إلى أي مكان ولا يقرأ أي ملف إكسل. المشروع ملف JSON في مجلد التطبيق نفسه، باسم المشروع.',
  'These are his building\'s own numbers: three bays of 5 m one way and two of 6 m the other, five floors, 3.1 m storeys, and the areal load the Loads screen computes. They are a starting point, not a claim about your building. Change any of them.': 'هذه أرقام مبناه هو: ثلاث بواكي 5 م في اتجاه وباكيتين 6 م في الآخر، وخمسة أدوار، وارتفاع دور 3.1 م، والحمل المساحي الذي تحسبه شاشة الأحمال. وهي نقطة بداية لا حكم على مبناك. غير أي منها.',
  'The app designs on its own and needs no file. Opening a workbook here is optional and is for checking only: his sheet\'s stored values are shown beside the app\'s numbers so a difference can be seen. Nothing on any design screen reads from it.': 'التطبيق يصمم بنفسه ولا يحتاج ملفا. وفتح ملف إكسل هنا اختياري وللمراجعة فقط: القيم المخزنة في الشيت تعرض بجانب أرقام التطبيق حتى يرى الفرق. ولا شيء في أي شاشة تصميم يقرأ منه.',
  'Derived from the grid below: {0} bays across {1} = {2} m, and {3} deep {4} = {5} m. Change the grid to change the building; this line follows it.': 'مشتق من الشبكة أدناه: {0} باكية في اتجاه {1} = {2} م، و{3} في الآخر {4} = {5} م. غير الشبكة يتغير المبنى؛ وهذا السطر يتبعها.',
  'Beam {0}, {1} spans': 'الكمرة {0}، عدد البحور {1}',
  '{0} saved': '{0} محفوظ',
  'inputs: {0}': 'المدخلات: {0}',
  'last saved {0}': 'آخر حفظ {0}',
  'no inputs yet': 'لا مدخلات بعد',
  'the diagram is bounded by': 'الحد اللي بيحكم الرسمة',
  'the maximum steel': 'الحد الأقصى للحديد',
  'the minimum steel': 'الحد الأدنى للحديد',
  'balanced bending': 'الانحناء المتوازن',
  'the point is above the balanced axial': 'النقطة فوق الحمل المحوري المتوازن',
  'the point is below the balanced axial': 'النقطة تحت الحمل المحوري المتوازن',
  'the concrete crushes before the steel yields':
      'الخرسانة بتنهار قبل ما الحديد يخضع',
  'the steel yields before the concrete crushes':
      'الحديد بيخضع قبل ما الخرسانة تنهار',
  'the curve': 'المنحنى',
  'points': 'نقطة',
  'units: kN·m across, kN up': 'الوحدات: ك.نيوتن·م أفقي، ك.نيوتن رأسي',
  'axial': 'محوري',
  'moment': 'عزم',
  'used': 'مستخدم',
  'probe': 'قراءة',
  'the section carries': 'المقطع بيشيل',
  'above the axial capacity': 'فوق قدرة المحوري',
  'on the curve': 'على المنحنى',
  'tap the diagram to read it, long-press to clear':
      'المس الرسمة تقراها، واضغط مطول تمسحها',
  'The point is the demand from the frame: it does not move when the steel changes. What moves with the steel is the curve, the capacity at that axial, the margin and the verdict.': 'النقطة هي الطلب اللي جاي من الإطار: مش بتتحرك لما الحديد يتغير. اللي بيتحرك مع الحديد هو المنحنى، والسعة عند نفس المحور، والهامش، والحكم.',
  'WHAT-IF is not a design: the engine sizes the steel from the section and the load. This ring shows what a different ring would do, and nothing here is written into the design.': 'WHAT-IF مش تصميم: المحرك هو اللي بيحدد الحديد من المقطع والحمل. الحلقة دي بتوريك إيه اللي هيحصل لو الحديد اتغير، ومفيش حاجة هنا بتتكتب في التصميم.',
  'COLUMN': 'العمود',
  'STRUCTURAL DESIGN': 'التصميم الإنشائي',
  'Get started': 'ابدأ',
  'WALLS': 'الحوائط',
  'THE EQUATIONS BEHIND THIS CHART': 'المعادلات اللي وراء الرسمة',
  "That axial capacity is the column section's line, not the wall's own capacity: eq 6-56, which the walls screen runs, is the number to hold a wall to for axial load.": 'قدرة الحمل المحوري دي خط مقطع العمود، مش قدرة الحائط نفسه: معادلة ⁦6-56⁩ اللي شاشة الحوائط بتشغلها هي الرقم اللي الحائط بيتحاكم عليه في الحمل المحوري.',
  'Open your own .xlsx. Nothing is bundled with the app.':
      'افتح ملف .xlsx من عندك. ولا ملف مرفق مع التطبيق.',

  'changed by you': 'معدل منك',
  '{0} cont': '{0} مستمر',
  '{0} cont + {1} extra{2}': '{0} مستمر + {1} إضافي{2}',
  ', {0} layers': ', {0} طبقة',
  'REVIEW: enter Pu, M2 and M1': 'مراجعة: أدخل Pu و M2 و M1',
  'REVIEW: enter ρ %': 'مراجعة: أدخل ρ %',
  'REVIEW: capacity undefined': 'مراجعة: القدرة غير محددة',

  'cl 4-2-5-3-1: 1.00 x (Mu/Qu) + la = {0} mm against ld + 0.30d = {1} mm, {2}; the third-of-steel rule and the 150 mm minimum are not checkable from a cut length': 'بند \u20684-2-5-3-1\u2069: \u20681.00\u2069 × (Mu/Qu) + la = {0} مم مقابل ld + \u20680.30d\u2069 = {1} مم، {2}؛ وقاعدة ثلث الحديد وحد \u2068150\u2069 مم لا يمكن فحصهما من طول قص',
  'met': 'مستوفى',
  'his ladder': 'سلمه',
  'below': 'أقل',
  'capacity': 'القدرة',

  'This device did not give the app a folder it can write to, so nothing you type now will be kept when the app closes. You can carry on working; the numbers are still computed.': 'هذا الجهاز لم يعط التطبيق مجلدا يكتب فيه، فلن يحفظ ما تكتبه الآن بعد إغلاق التطبيق. ويمكنك أن تعمل؛ فالأرقام تحسب كما هي.',
  'What exactly failed': 'ما الذي فشل بالضبط',
  'Hide the details': 'أخف التفاصيل',
  'The grid and the floors': 'الشبكة والأدوار',
  'The areal loads': 'أحمال المساحات',
  'The slab': 'البلاطة',
  'The beam line': 'خط الكمرة',
  'The column groups': 'مجموعات الأعمدة',
  'The footings': 'القواعد',
  'The pile cap': 'القاعدة الخازوقية',
  'The punching checks': 'فحوص الاختراق',
  'The walls': 'الحوائط',
  'The cover inputs': 'مدخلات الغطاء',
  'The frame loads': 'أحمال الإطار',
  'there are no footings in the project yet, so there is nothing to schedule':
      'مفيش قواعد في المشروع لسه، فمفيش حاجة تتجدول.',
  'there is no pile cap in the project yet, so there is nothing to schedule':
      'مفيش قاعدة خازوقية في المشروع لسه، فمفيش حاجة تتجدول.',
  'there is no combined footing in the project yet, so there is nothing to schedule':
      'مفيش قاعدة مشتركة في المشروع لسه، فمفيش حاجة تتجدول.',
  'there are no walls in the project yet, so there is nothing to schedule':
      'مفيش حوائط في المشروع لسه، فمفيش حاجة تتجدول.',
  '{0} columns have no designed section for every storey, so the storeys without one are drawn on the section you entered.': '{0} عمود من غير مقطع مصمم لكل دور، فالأدوار اللي مفيهاش مقطع مرسومة على المقطع اللي إنت دخلته.',
  'No project is open, so there is nothing to report. Open a project, or make one, and the page is made from its own numbers.': 'مفيش مشروع مفتوح، فمفيش حاجة تتطبع. افتح مشروع أو اعمل واحد، والورقة تتعمل من أرقامه هو.',
  // Internal forces and influence lines
  'Internal forces': 'أفعال القوى الداخلية',
  'N · Q · M AND INFLUENCE LINES': 'N و Q و M وخطوط التأثير',
  'Simple': 'بسيطة',
  'Cantilever': 'كابولي',
  'Propped': 'مشنبة',
  'Fixed ends': 'مثبتة الطرفين',
  'Overhanging': 'بأطراف خارجية',
  '2 spans': 'بحرين',
  '3 spans': 'تلاتة بحور',
  'Truss': 'جمالون',
  'Point': 'مركز',
  'Uniform': 'منتظم',
  'Partial': 'منتظم جزئي',
  '{0} · {1} kN · at {2} m': '{0} · {1} kN · عند {2} م',
  'NO RESULT': 'لا نتيجة',
  'A truss carries its load at a joint, not between two joints. Move the load to a joint.':
      'الجمالون يحمل حمله عند العقدة، مش بين عقدتين. حرك الحمل على عقدة.',
  'Unstable: {0}': 'غير مستقر: {0}',
  'A missing value is not zero: the structure is not solved, so nothing is drawn.':
      'القيمة الناقصة مش صفر: الشكل مش محلول، فمفيش حاجة ترسم.',
  'Axial force N': 'قوة محورية N',
  'Shear Q': 'قص Q',
  'Bending moment M': 'عزم انحناء M',
  'The three diagrams come from one solve of the line as it is drawn: the loads in their positions, the supports as they are set, and the values written at every point where the diagram changes and at every extreme.': 'الرسمات التلاتة من حل واحد للخط زي ما هو مرسوم: الأحمال في مكانها، والركائز زي ما هي مضبوطة، والقيم مكتوبة عند كل نقطة يتغير عندها الرسم وعند كل حد أقصى.',
  'ARITHMETIC ONLY': 'حسابي فقط',
  'Section at {0} m on member {1}': 'المقطع عند {0} م على العضو {1}',
  'Influence line · {0}': 'خط التأثير · {0}',
  'Reaction A': 'رد الفعل A',
  'Reaction B': 'رد الفعل B',
  'Shear at section': 'قص عند المقطع',
  'Moment at section': 'عزم عند المقطع',
  'Axial at section': 'محوري عند المقطع',
  'AT THE LIVE LOAD': 'عند الحمل الحي',
  'Ordinate under the load': 'الترتيبة تحت الحمل',
  'Extreme over the line': 'الحد الأقصى على الخط',
  'Extreme at': 'الحد الأقصى عند',
  'The ordinate is the response per unit of moving load: multiply it by a load in that position to get that load\'s share of the section response. The extreme over the line is the worst position a single load can take.': 'الترتيبة هي الاستجابة لكل وحدة حمل متحرك: اضربها في حمل واقف في المكان ده تطلع نصيب الحمل من استجابة المقطع. والحد الأقصى على الخط هو أوحش مكان يقف فيه حمل واحد.',
  'N, Q, M, influence lines': 'N و Q و M وخطوط التأثير',

  'VERIFIED AGAINST': 'متحقق ضد',
  'Three equal spans of {0} m, one point load of {1} kN at 0.6L in the first span. The three-moment equation worked by hand gives M at the second support {2} kN·m, at the third {3}, and reactions {4} / {5} / {6} / {7} kN. This engine returns the same numbers to 1e-6, and the moment under the load is {8} kN·m, not the simple beam\'s {9}.': 'تلات بحور متساوية {0} م، وحمل نقطي واحد {1} كيلونيوتن عند 0.6L في البحر الأول. معادلة العزوم التلاتة محلولة باليد بتعطي عزم عند الركيزة التانية {2} ك.نيوتن.م، وعند التالتة {3}، وتفاعلات {4} / {5} / {6} / {7} ك.نيوتن. والمحرك بيرجع نفس الأرقام بفرق أقل من 1e-6، والعزم تحت الحمل {8} ك.نيوتن.م مش {9} بتاعة الكمرة البسيطة.',
  'A negative reaction is not a mistake: a continuous beam lifts at the far support when one span is loaded, and nothing in this model holds it down. A support that cannot hold down would need the beam re-solved without it.': 'التفاعل السالب مش غلط: الكمرة المتصلة بترتفع عند الركيزة البعيدة لما بحر واحد يتحمل، ومفيش حاجة في الموديل ده ماسكاها لتحت. والركيزة اللي مش بتقدر تمسك لتحت لازم الكمرة تتحل تاني من غيرها.',

  'AGREES TO 1e-6': 'مطابق ل 1e-6',
  'DISAGREES BY {0}': 'مختلف بمقدار {0}',
  'No closed form on this screen covers this shape with this load, so nothing is claimed here. The engine is held by its own reference tests: the simple beam, the cantilever, the fixed-ended beam, two and three equal spans, and the reference triangle of an influence line.': 'مفيش حل مغلق على الشاشة دي يغطي الشكل ده بالحمل ده، فمفيش حاجة متحققة هنا. والمحرك متمسك بتستاته المرجعية: الكمرة البسيطة، الكابولي، المثبتة الطرفين، البحرين والتلاتة، ومثلث خط التأثير.',
  '{0} · {1} kN · at {2} m ({3}L)': '{0} · {1} ك.نيوتن · عند {2} م ({3}L)',
  'Quantity': 'الكمية',
  'Closed form': 'الحل المغلق',
  'This engine': 'المحرك',
  'Simple beam, point load': 'كمرة بسيطة، حمل مركز',
  'Simple beam, uniform load': 'كمرة بسيطة، حمل منتظم',
  'Cantilever, point load': 'كابولي، حمل مركز',
  'Cantilever, uniform load': 'كابولي، حمل منتظم',
  'Fixed-ended beam, point load at midspan': 'مثبتة الطرفين، حمل في النص',
  'Fixed-ended beam, uniform load': 'مثبتة الطرفين، حمل منتظم',
  'Two equal spans, point load in the first': 'بحرين متساويين، حمل في الأول',
  'Two equal spans, uniform load on both':
      'بحرين متساويين، حمل منتظم على الاتنين',
  'Three equal spans, point load in the first':
      'تلات بحور متساوية، حمل في الأول',
  'Three equal spans, uniform load on all':
      'تلات بحور متساوية، حمل منتظم على الكل',
  'M under the load': 'العزم تحت الحمل',
  'Reaction C': 'رد الفعل C',
  'Reaction D': 'رد الفعل D',
  'M at the root': 'العزم عند التثبيت',
  'Reaction': 'رد الفعل',
  'M at the left end': 'العزم عند الطرف الشمالي',
  'M at the right end': 'العزم عند الطرف اليميني',
  'M at midspan': 'العزم عند منتصف البحر',
  'M at the middle support': 'العزم عند الركيزة الوسطى',
  'M at the second support': 'العزم عند الركيزة التانية',
  'M at the third support': 'العزم عند الركيزة التالتة',

  // About
  'RC Design Suite · ECP 203 / 2025':
      'RC Design Suite · الكود المصري 203 / 2025',
  // The update notice. It is the one screen the app puts in front of
  // everything else, so it says which build is on the phone, which one it
  // wants, and what the phone is doing about it right now.
  'Update available': 'يوجد تحديث',
  'Installed': 'المثبت عندك',
  'Newest release': 'أحدث إصدار',
  'A newer release is published. The app downloads it and opens the install screen; Android needs one tap from you there, because no app installs itself.': 'نزل إصدار أحدث من التطبيق. التطبيق ينزله ويفتح شاشة التثبيت، وأندرويد محتاج ضغطة منك هناك، لأن مفيش تطبيق بيثبت نفسه.',
  'Downloading the update…': 'بيتنزل التحديث…',
  'The update is downloaded. Install it to finish.':
      'التحديث اتنزل. ثبته عشان يخلص.',
  'Android needs your permission once: allow this app to install apps, then come back and press Install. The file comes from the same place the app was installed from, so it replaces the old copy and keeps your projects.': 'أندرويد محتاج إذن منك مرة واحدة: اسمح للتطبيق إنه يثبت تطبيقات، وبعدين ارجع واضغط تثبيت. والملف من نفس المكان اللي اتثبت منه التطبيق، فبيتثبت فوق القديم وبيحتفظ بمشاريعك.',
  'The update did not finish.': 'التحديث ما كملش.',
  'Download update': 'تحميل التحديث',
  'Downloading…': 'بيتنزل…',
  'Install': 'تثبيت',
  'Open settings': 'فتح الإعدادات',
  'Retry': 'إعادة المحاولة',
  'Later': 'لاحقا',
  'Starting the download…': 'بيبدأ التنزيل…',
  'Got it': 'تمام',
  'axial only, moment not entered': 'محوري بس — العزم لسه مش مدخل',
  'Axial load only: the frame\'s moments are not entered, so this size is smaller than the real one.':
      'الحمل المحوري بس: عزوم الإطار مش مدخلة، فالمقاس ده أصغر من الحقيقي.',
  'The download did not finish.': 'التنزيل ما كملش.',
  'This release was published without a usable hash, so it will not be downloaded or installed.':
      'الإصدار ده نزل من غير بصمة صالحة، فمش هينزل ومش هيتثبت.',
  'Notifications are off: the app will tell you here when there is an update.':
      'الإشعارات مقفولة: هنقولك جوه التطبيق لما يبقى فيه تحديث.',
  'The update is downloaded, but the phone did not open the install screen.':
      'التحديث اتنزل، بس الموبايل مافتحش شاشة التثبيت.',
  'No connection.': 'مفيش اتصال بالنت.',
  'The file arrived incomplete. Try again.': 'الملف وصل ناقص، جرب تاني.',
  'You have {0} · New {1}': 'عندك {0} · الجديد {1}',
  'Open settings to allow install': 'فتح الإعدادات للسماح بالتثبيت',
  'Downloading… {0}': 'بيتنزل… {0}',
  'The app downloads it and opens the install screen. Android needs one tap from you there, because no app installs itself.': 'التطبيق ينزله ويفتح شاشة التثبيت، وأندرويد محتاج ضغطة واحدة منك هناك، لأن مفيش تطبيق بيثبت نفسه.',
  'Download from the page': 'نزل من الصفحة',
  'The release file is not there.': 'ملف الإصدار مش موجود.',
  'No room on the phone for it.': 'مفيش مساحة على الموبايل.',
  'The server answered with an error.': 'السيرفر رد بخطأ.',
  // The line in Settings, which is the state and not the log.
  'You are on the newest version · {0} · {1}':
      'أنت على أحدث إصدار · {0} · الساعة {1}',
  'A new version is published · {0} · {1}': 'فيه إصدار جديد · {0} · الساعة {1}',
  // The download's own line: the percentage first, then the sizes.
  '{0} · {1} of {2}': '{0} · {1} من {2}',
  // Site layout — the empty-model module. Keys are the English the screen
  // passes to tr(); a key that is missing prints its English, which is visible
  // in a render rather than silently blank.
  'Site': 'الموقع',
  'Columns from the plot': 'أعمدة من قطعة الأرض',
  'Site layout': 'توزيع الموقع',
  'BEAMS / BY LINE': 'الكمرات / خط بخط',
  // The bar schedule: the name of each element row, the role of each bar in it,
  // and the word a row carries when its input is missing. These are the labels
  // the schedule table prints; a role is a bar's job, not a word of prose.
  'hollow-block slab': 'بلاطة بلوك مفرغ',
  'Stair': 'سلم',
  'NO LOADS': 'مفيش أحمال',
  'the project carries no design load, so no steel is printed for that element until the loads are entered': 'المشروع مفيهوش حمل تصميم، فمفيش حديد مطبوع للعنصر ده لحد ما الأحمال تتكتب',
  'an input the element is designed from is not entered in the project, and the row names which one':
      'فيه مدخل العنصر متصمم عليه مش مكتوب في المشروع، والسطر بيسمي المدخل',
  'Not entered: the nominal maximum aggregate size (Inputs → Cover → aggregate size). cl. 7-3-3-1 item ب asks for a clear gap of at least one and a half times the aggregate, and the aggregate is this project\'s own, so no bar is printed until it is entered. A row checked against a 20 mm default would be a row about another building.': 'مش مدخل: أكبر مقاس اسمي للركام (المدخلات → الغطاء → مقاس الركام). وبند 7-3-3-1 فقرة ب بيطلب مسافة صافية لا تقل عن مرة ونصف الركام، والركام بتاع المشروع ده نفسه، فمفيش سيخ مطبوع لحد ما يتكتب. والسطر اللي بيتفحص على افتراضي 20 مم يبقى سطر عن مبنى تاني.',
  'the shear design produced no link spacing, so there is no link count':
      'تصميم القص مطلعش تباعد كانات، فمفيش عدد كانات',
  'the model has no column locations for footings yet, so there is nothing to schedule':
      'الموديل لسه مفيهوش مواضع أعمدة للقواعد، فمفيش حاجة تتفرد',
  'the one-way engine gives no hogging steel for this panel, so there is no top bar call to schedule':
      'محرك الاتجاه الواحد مابيديش حديد سالب للبلاطة دي، فمفيش سيخ علوي يتفرد',
  'the engine produced no bottom bar count for this footing, so there is no layout to schedule':
      'المحرك مطلعش عدد أسياخ سفلي للقاعدة دي، فمفيش توزيع يتفرد',
  'the engine produced no top bar count for this footing, so there is no layout to schedule':
      'المحرك مطلعش عدد أسياخ علوي للقاعدة دي، فمفيش توزيع يتفرد',
  'waffle slab': 'بلاطة معصبة',
  'bar cut-off check': 'فحص قطع الأسياخ',
  'lap in axial tension': 'التراكب في الشد المحوري',
  'tank': 'خزان',
  'Waste allowance': 'سماح الهدر',
  'concrete': 'الخرسانة',
  'NOT ENTERED': 'مش مدخلة',
  'all cap bars': 'كل أسياخ القاعدة الخازوقية',
  'all combined-footing bars': 'كل أسياخ القاعدة المشتركة',
  'all footing bars': 'كل أسياخ القاعدة',
  'all wall bars': 'كل أسياخ الحائط',
  'bottom, along the length': 'سفلي، على الطول',
  'bottom, the span direction': 'سفلي، اتجاه البحر',
  'central band, B direction': 'الشريط الأوسط، اتجاه B',
  'central band, L direction': 'الشريط الأوسط، اتجاه L',
  'clear spacing, cl. 7-3-3-1 ب': 'المسافة الصافية، cl. 7-3-3-1 ب',
  'column splice': 'وصلة عمود',
  'crossties': 'كانات ربط',
  'link bend': 'انحناء الكانة',
  'top, along the length': 'علوي، على الطول',
  'top, over the supports': 'علوي، فوق الركائز',
  'torsion bars': 'أسياخ فتل',
  'torsion links': 'كانات فتل',
  'transverse': 'عرضي',
  'vertical, each face': 'رأسي، كل وش',

  'COLUMNS': 'الأعمدة',
  'WHY': 'السبب',
  'SUGGESTION': 'اقتراح',
  'THE PLOT': 'قطعة الأرض',
  'THE INPUTS': 'المدخلات',
  'WHY THIS GRID': 'ليه الشبكة دي',
  'WHAT DOES NOT HOLD': 'اللي مش متماسك',
  'WHAT THIS MODULE DOES NOT DO': 'اللي الموديول ده مش بيعمله',
  'Rectangle': 'مستطيل',
  'L shape': 'شكل L',
  'Triangle': 'مثلث',
  'Corners': 'الأركان',
  'Notch width': 'عرض القطع',
  'Notch depth': 'عمق القطع',
  'Base': 'القاعدة',
  'Height': 'الارتفاع',
  'Apex from the left end': 'الرأس من الطرف الشمالي',
  'Steel grade  fy': 'رتبة الحديد fy',
  'Smallest bay, if you want one': 'أصغر باكية، لو عايزها',
  'Ground slope': 'ميل الأرض',
  'The ground falls towards': 'الميل ناحية',
  'Bays': 'البحور',
  'Max bay': 'أكبر باكية',
  'EVERY COLUMN': 'كل عمود',
  'kind': 'النوع',
  'x, y': 'x, y',
  'live': 'حي',
  'Take this grid into the model': 'خد الشبكة دي في الموديل',
  'A suggestion, not a design. Nothing here is written into the model: this is a proposed grid for you to take, change or throw away.': 'اقتراح، مش تصميم. مفيش حاجة هنا بتتكتب في الموديل: دي شبكة مقترحة تاخدها أو تعدلها أو ترميها.',
  'Suggest a grid from the plot': 'اقترح شبكة من قطعة الأرض',
  'The plot is not a closed shape yet.': 'قطعة الأرض لسه مش شكل مقفول.',
  'No grid is suggested until these are in:':
      'مفيش اقتراح شبكة قبل ما دول يتحطوا:',
  'The plot needs at least three corners.':
      'قطعة الأرض محتاجة 3 زوايا على الأقل.',
  'The plot boundary crosses itself, so it has no area to lay out.':
      'حدود قطعة الأرض بتتقاطع مع نفسها، فمفيش مساحة تتوزع.',
  'The plot area is under 1 m2.': 'مساحة الأرض أقل من 1 م².',
  'Number of floors is missing.': 'عدد الأدوار ناقص.',
  'Live load is missing.': 'الحمل الحي ناقص.',
  'Slab thickness is missing.': 'سمك البلاطة ناقص.',
  'Steel grade fy is missing.': 'رتبة الحديد fy ناقصة.',
  'Concrete grade fcu is missing.': 'رتبة الخرسانة fcu ناقصة.',
  'The minimum bay you set is not a length.': 'أصغر باكية حطيتها مش طول.',
  'A slope was entered without the direction it falls in.':
      'الميل اتكتب من غير الاتجاه اللي بينزل فيه.',
  'the loads screen holds the project value': 'شاشة الأحمال هي مصدر القيمة',
  'what the bay is measured against': 'الباكية اللي بيتقاس عليها',
  'left blank: no lower limit is applied': 'فاضية: مفيش حد أدنى',
  'blank: the plot is taken as level': 'فاضية: الأرض بتتحسب مستوية',
  '0 is +x, 90 is +y; used only when a slope is entered':
      '0 يعني +س، و90 يعني +ص؛ بتتحسب لما الميل يتكتب بس',
  // Site layout — the labels on the empty-model screen. A missing key
  // prints its English, which is visible in a render rather than blank.
  'Every bay here is 5.0 by 6.0 m, so L/S is 1.20 and all {0} panels are two-way. Each one is designed now: thickness from his own solid-slab expression, moments in both directions, steel in both directions, flexure and shear checked. Two routes are shown because they disagree, and the reason is stated on the panel: the code route of Eq 4-82 and Eq 6-8, and the plate coefficient table the workbook itself designs from, whose coefficients have no identified source in the code.': 'كل باكية هنا 5.0 في 6.0 م، أي L/S = 1.20، وعدد البلاطات {0} كلها باتجاهين. كل بلاطة مصممة الآن: السمك من تعبير الشيت نفسه للبلاطة المصمتة، والعزوم في الاتجاهين، والحديد في الاتجاهين، مع فحص الانحناء والقص. وتعرض طريقتان لأنهما تختلفان، والسبب مكتوب على البلاطة: طريقة الكود بمعادلتي \u20664-82\u2069 و\u20666-8\u2069، وجدول معاملات اللوحة الذي يصمم به الشيت نفسه ومعاملاته بلا مصدر محدد في الكود.',
  'REVIEW: the source of the plate coefficient table is not identified in ECP 203-2025 (the workbook records this at Tables!A251). The code equations give {0} and {1} sagging, the table gives {2} and {3}; the design takes the larger of the two in each direction, so the sagging steel is {4} and {5} mm²/m. The hogging steel comes from the table route alone.': 'مراجعة: مصدر جدول معاملات البلاطة غير محدد في الكود المصري \u2066203-2025\u2069 (والشيت نفسه يسجل ذلك في جداول!A251). معادلات الكود تعطي {0} و{1} عزم موجب، والجدول يعطي {2} و{3}، والتصميم يأخذ الأكبر من الطريقتين في كل اتجاه، فيكون حديد العزم الموجب {4} و{5} مم²/م. وحديد العزم السالب من الجدول وحده لأن معادلات الكود لا تعطي عزما عند الركيزة.',
  'not his current file': 'ليس ملفه الحالي',
  'Bay limit': 'حد الباكية',
  'Slab min': 'أقل سمك للبلاطة',
  'slab engine': 'محرك البلاطات',
  'static loads': 'أحمال إستاتيكية',

  // The site layout screen: the long sentences it prints, in Arabic. A
  // number keeps its placeholders and its engineering symbol.
  '{0} columns on {1} bays by {2} bays. Bays {3} m by {4} m, centre to centre. Tap a column for what it carries. The effective span is shorter by half a beam at each end, and this project has no beam widths yet, so the slab is held to the larger of the two spans.': '{0} عمود على {1} باكية × {2} باكية. البواكي {3} م × {4} م، من المركز للمركز. اضغط على عمود تشوف بيحمل إيه. الباكية الفعلي أقل بنص كمرة من كل ناحية، والمشروع ده لسه مفيهوش عرض كمرات، فالبلاطة ماسكة على البحر الأكبر من الاتنين.',
  'Closest two columns: {0} m apart ({1}). Smallest allowed: {2} m - a {3} m column, its footing projection on both sides, and the clear space two footings need (office rule, computed in minColumnSpacingM). Anything closer is merged into one column.': 'أقرب عمودين: {0} م بينهم ({1}). أقل مسافة مسموحة: {2} م — عمود {3} م، وبروز القاعدة على الناحيتين، والفراغ الصافي اللي لازم بين قاعدتين (أصل تفصيل، محسوب في \u2068minColumnSpacingM\u2069). أي حاجة أقرب بتتدمج في عمود واحد.',
  'A second limit, for a different reason: under {0} m the two footings touch, because each is at least {1} m wide ({2} m column + 2 x {3} m projection) before it carries any load, and once each is sized for its own column there is no soil left between them. The {4} m limit above is about the columns merging; this one is about the footings touching.': 'حد تاني لسبب مختلف: تحت {0} م القاعدتين بيتلامسوا، لأن عرض كل واحدة {1} م على الأقل ({2} م عمود + 2 × {3} م بروز) قبل ما تشيل أي حمل، ولما كل واحدة تتقدر لعمودها ميفضلش تراب بينهم. حد {4} م اللي فوق عن اندماج الأعمدة؛ وده عن تلامس القواعد.',
  'Written to the project as layout.combinedPairs. The footings module does not read it yet: that wiring is the next step, and until it is done this list is what it has to be given.': 'بيتكتب في المشروع باسم layout.combinedPairs. موديول القواعد لسه مبيقراهوش: التوصيلة دي هي الخطوة الجاية، ولحد ما تتعمل، الليستة دي هي اللي لازم تتبعتله.',
  'at {0}, {1} m  ·  carries {2} m²  ·  live load {3} kN over {4} floors  ·  base {5} m below the highest ground point': 'عند {0}، {1} م · بيحمل {2} م² · حمل حي {3} ك.ن على {4} أدوار · القاعدة {5} م تحت أعلى نقطة في الأرض',
  'Areas are the Voronoi cell of each column clipped to the plot, so they add up to the plot area rather than being assumed from the bay. The live load is the only load this module has; the dead load belongs to the loads screen.': 'المساحات هي خلية فورونوي لكل عمود مقصوصة على الأرض، فمجموعها بيساوي مساحة الأرض بدل ما تفترض من الباكية. الحمل الحي هو الحمل الوحيد في الموديول ده؛ الحمل الدائم بتاع شاشة الأحمال.',
  kWaiverFyCorrectionNote: 'بند 4-3-1-3-1 (ب)، مطبوع ص. 4-65: قيم الجدول تقسم على المعادلة [4-81]. الجدول مقرر عند fy = 420 ميجا باسكال والمشروع ده عند {0}، فنسب L/d مقسومة على 0.40 + fy/700 = {1}: فوق 420 النسبة بتصغر والبلاطة بتتخن، وتحتها النسبة بتكبر والبلاطة بترق',
  'A panel sits at exactly 6.00 m, where the clause is not consistent: para (a) says under 6 m, para (d) says over 6 m, and the table title says up to 6 m. It is on the limit - check the deflection calculation.': 'فيه لوح على 6.00 م بالظبط، والبند مش متسق: فقرة (أ) بتقول أقل من 6 م، و(د) بتقول أكثر من 6 م، وعنوان الجدول بيقول لحد 6 م. ده على الحد — راجع حساب الترخيم.',
  'The grid direction is the one that needs the fewest columns after the spacing limit is applied, among the directions of the plot\'s own edges. Every direction tried is listed with what it would cost, so the choice can be argued with.': 'اتجاه الشبكة هو اللي بيحتاج أقل عدد أعمدة بعد تطبيق حد المسافات، من بين اتجاهات حواف الأرض نفسها. كل اتجاه اتجرب مكتوب بتكلفته، فالاختيار يبقى قابل للنقاش.',
  'It does not design a column, a beam, a footing or a slab, and it does not claim the layout is safe: it proposes where the supports go and checks each bay against the slab thickness you entered. Column sizes, reinforcement, punching and settlement belong to their own modules. Live loads come from the load code, which this app does not carry, so the live load is your number, not ours.': 'مش بيصمم عمود ولا كمرة ولا قاعدة ولا بلاطة، ومش بيقول إن التوزيع آمن: بيقترح مكان الركائز وبيراجع كل باكية على سمك البلاطة اللي إنت دخلته. مقاسات الأعمدة والتسليح والاختراق والهبوط بتاعة موديولاتها. الأحمال الحية بتيجي من كود الأحمال، والتطبيق ده مش شايله، فالحمل الحي رقمك إنت مش رقمنا.',
  '{0} mm carries it without a deflection calculation; at {1} mm the deflection is calculated':
      '{0} مم تكفي من غير حساب ترخيم؛ وعند {1} مم الترخيم بيتحسب',

  // The site layout's reasons: every sentence the engine prints under WHY,
  // and the source line under each one. A reason is a template with slots, so
  // the key is the template with its slots still in it and trf() fills them
  // after the Arabic is chosen. A clause, an equation, a page and a symbol
  // stay Latin as he asked; only the words around them are Arabic.
  'Largest short span {0} m for a {1} mm solid slab at L/S = {2} and beta_p = {3}: the span at which the slab meets both limits the code puts on it - Eq 4-82 (cl. 4-3-1-3-2, p. 4-66) and the a/divisor minimum of cl. 6-2-1-3-2 (p. 6-7, a/35 to a/45 by continuity) for a two-way panel, cl. 6-2-1-2-1 item 2 (p. 6-4, L/30 to L/40) for a one-way one, and never below the 80 mm of cl. 6-2-1-2-1 item 3. The conditions are spans under 6 m, a live load up to 5 kN/m2, non-structural elements that tolerate deflection, and stiff beams; this module reads the first two from your inputs, declares the third, and does not check the fourth. The span it is held to is the bay centre to centre, not the effective span: the project carries no beam widths yet, so the half beam at each end is not taken off, and the number is on the larger side.': 'أكبر بحر قصير {0} م لبلاطة مصمتة سمكها {1} مم عند L/S = {2} وbeta_p = {3}: وهو البحر اللي البلاطة عنده بتحقق الشرطين اللي الكود بيحطهم عليها، معادلة 4-82 (بند 4-3-1-3-2، ص. 4-66) وحد a/المقسوم عليه في بند 6-2-1-3-2 (ص. 6-7، من a/35 إلى a/45 حسب الاستمرارية) للبلاطة باتجاهين، وبند 6-2-1-2-1 فقرة 2 (ص. 6-4، من L/30 إلى L/40) للبلاطة باتجاه واحد، ومش أقل من 80 مم في بند 6-2-1-2-1 فقرة 3. والشروط هي بحور أقل من 6 م، وحمل حي لحد 5 ك.نيوتن/م²، وعناصر غير إنشائية بتتحمل الترخيم، وكمرات جاسئة؛ والموديول ده بيقرا أول شرطين من مدخلاتك، وبيعلن التالت، ومابيتحققش من الرابع. والبحر اللي بيتقاس عليه هو الباكية من المركز للمركز، مش البحر الفعلي: المشروع لسه مفيهوش عرض كمرات، فنص الكمرة عند كل طرف مش مطروح، والرقم على الجانب الأكبر.',
  'Bays {0} m by {1} m. {2} bays across {3} m and {4} bays across {5} m: one bay fewer in either direction would give a span above {6} m.': 'بواكي {0} م × {1} م. و{2} بواكي على {3} م و{4} بواكي على {5} م: باكية أقل في أي اتجاه تخلّي البحر أكبر من {6} م.',
  'The grid runs with the plot axes, which is also parallel to the plot\'s longest edge: {0} columns. Every edge of this plot runs on the two axes, so there was no other direction to try. A grid parallel to the boundary puts the beams parallel to the walls.': 'الشبكة ماشية على محاور الأرض، وهي كمان موازية لأطول حافة فيها: {0} عمود. وكل حواف الأرض دي على المحورين، فمفيش اتجاه تاني يتجرب. والشبكة الموازية للحد بتخلي الكمرات موازية للحيطان.',
  '{0} columns: {1} at the plot corners, {2} on the boundary, {3} inside. A boundary corner is a support, not a place to span across; the boundary columns stand where the grid lines cross the edge, and where the spacing rule removed one, the gap it left is listed below.': '{0} عمود: {1} على زوايا قطعة الأرض، و{2} على الحدود، و{3} جوه. وركن الحد ركيزة، مش مكان يتعداه بحر؛ وأعمدة الحد واقفة حيث خطوط الشبكة بتقطع الحافة، وحيث قاعدة المسافات شالت عمود، الفراغ اللي سابته مكتوب تحت.',
  'No two columns are closer than {0} m. The closest pair is {1} at {2} m. The limit is {3} m = {4} m column + 2 x {5} m footing projection + {6} m clear between two footings: below that the pair is one column on a combined footing, so it is merged into one.': 'مفيش عمودين أقرب من {0} م. وأقرب عمودين {1} على {2} م. والحد {3} م = عمود {4} م + 2 × بروز القاعدة {5} م + {6} م صافي بين قاعدتين: وأقل من كده العمودين يبقوا عمود واحد على قاعدة مشتركة، فبيتدمج في عمود واحد.',
  'Each column carries the plot area nearest to it, its Voronoi cell clipped to the plot. They sum to {0} m2 against a plot of {1} m2.': 'كل عمود بيشيل مساحة الأرض الأقرب له، وهي خلية فورونوي مقصوصة على الأرض. ومجموعها {0} م² مقابل أرض {1} م².',
  'The most elongated panel is {0}:1, at or under {1}:1, so every panel is designed two-way - the route the slab engine covers.': 'أطول بلاطة نسبة أبعادها {0}:1، وهي على {1}:1 أو أقل، فكل البلاطات متصممة باتجاهين، وهي الطريقة اللي محرك البلاطات بيغطيها.',
  'No smallest bay was entered, so no lower limit is applied. A narrow bay is uneconomical, not unsafe, and this engine will not invent the limit.': 'مفيش أصغر باكية اتكتبت، فمفيش حد أدنى بيتطبق. والباكية الضيقة غير اقتصادية، مش غير آمنة، والمحرك ده مش هيخترع الحد.',
  'cl 4-3-1-3-1(b) prints "divide by Eq (4-81)", and the table is divided by it here. The table is stated for fy = 420 and this project is at fy = {0} MPa, so the L/t ratios here are divided by 0.40 + fy/700 = {1}: above 420 the ratio shrinks and the slab is thicker, below 420 it grows and the slab is thinner.': 'بند 4-3-1-3-1(ب) مطبوع فيه «يقسم على المعادلة (4-81)»، والجدول هنا مقسوم عليها. والجدول مقرر عند fy = 420 والمشروع ده عند fy = {0} MPa، فنسب L/t هنا مقسومة على 0.40 + fy/700 = {1}: فوق 420 النسبة بتصغر والبلاطة بتتخن، وتحتها النسبة بتكبر والبلاطة بترق.',
  'The ground falls {0} m across the plot at {1} percent. The plan does not change: the bases step to follow the ground, from 0 at the highest corner to {2} m at the lowest.': 'الأرض بتنزل {0} م على قطعة الأرض بميل {1} بالمائة. والمسقط مابيتغيرش: القواعد بتتدرج تتبع الأرض، من 0 عند أعلى ركن ل {2} م عند أقل ركن.',
  'Ground fall {0} m: foundation levels, retaining and steps are not part of this module.': 'فرق منسوب الأرض {0} م: مناسيب الأساسات والحوائط الساندة والدرج مش جزء من الموديول ده.',
  'The grid runs with the plot axes, which is also parallel to the plot\'s longest edge: {0} columns. The next orientation tried ({1} deg) would need {2}. A grid parallel to the boundary puts the beams parallel to the walls.': 'الشبكة ماشية على محاور الأرض، وهي كمان موازية لأطول حافة فيها: {0} عمود. والاتجاه التالي اللي اتجرب ({1} درجة) كان هيتطلب {2}. والشبكة الموازية للحد بتخلي الكمرات موازية للحيطان.',
  'No bay is below {0} m, the smallest bay you set.':
      'مفيش باكية أقل من {0} م، وهي أصغر باكية حطيتها.',
  'The opening takes {0} m² of floor out of the plot, and {1} grid positions inside it are not columns. The floor it removes is not carried by the columns whose cells touch it.': 'الفتحة بتشيل {0} م² من بلاط الأرض، و{1} موضع شبكة جواها مش أعمدة. والبلاط اللي بتشيله مش محمول على الأعمدة اللي خلاياها بتلمسها.',
  '{0} candidate positions were within {1} m of a stronger one and became that column: two columns that close are one column.': '{0} موضع مرشح كان في حدود {1} م من موضع أقوى واتحول ليه: عمودين بالقرب ده يبقوا عمود واحد.',
  'Panel at bay {0}-{1} has a short span of {2} m, below the {3} m you set.': 'البلاطة عند الباكية {0}-{1} بحرها القصير {2} م، أقل من {3} م اللي حطيتها.',
  'Columns {0} and {1} are {2} m apart. The two footings cannot stand apart at that spacing - each is at least {3} m wide before it carries any load - so the pair is a combined footing, or the two columns are one column. The pair is carried to the footings module as a combined-footing pair.': 'العمودين {0} و{1} بينهم {2} م. والقاعدتين مش ممكن يبقوا منفصلين على المسافة دي، وعرض كل واحدة {3} م على الأقل قبل ما تشيل أي حمل، فالاتنين يبقوا قاعدة مشتركة، أو العمودين يبقوا عمود واحد. والاتنين بيتنقلوا لموديول القواعد كقاعدة مشتركة.',
  'No layout meets the {0} m smallest bay you set: the slab thickness does not carry a bay that wide. The limit was dropped, and the bays below are what the thickness allows.': 'مفيش توزيع يحقق أصغر باكية {0} م اللي حطيتها: سمك البلاطة مابيشيلش باكية بالعرض ده. والحد اتشال، والبواكي تحت هي اللي السمك بيسمح بيها.',
  'Panel at bay {0}-{1} is {2}:1, over {3}:1. It would be designed one-way, where ECP 203-2025 Table 4-10 (p.4-65) governs and the thickness rule used here does not apply.': 'البلاطة عند الباكية {0}-{1} نسبة أبعادها {2}:1، أكبر من {3}:1. ودي هتتصمم باتجاه واحد، وهناك الكود المصري 203-2025 جدول 4-10 (ص.4-65) هو الحاكم، وقاعدة السمك المستخدمة هنا مش بتنطبق.',
  'cl. 4-3-1-3-2, p. 4-66 (Eq 4-82) and cl. 6-2-1-3-2 (p.6-7), p. 6-7 (a/35..45)': 'بند 4-3-1-3-2، ص. 4-66 (معادلة 4-82) وبند 6-2-1-3-2 (ص.6-7)، ص. 6-7 (a/35..45)',
  'engineering origin (fewest supports among the edge directions of the plot)':
      'أصل هندسي (أقل عدد ركائز بين اتجاهات حواف الأرض)',
  'engineering origin (geometry)': 'أصل هندسي (الهندسة)',
  'engineering origin (footing geometry), computed in minColumnSpacingM':
      'أصل هندسي (هندسة القواعد)، محسوب في \u2068minColumnSpacingM\u2069',
  'ECP 203-2025 Table 4-1 (one-way from 2:1) and lib/slab_two_way.dart': 'الكود المصري 203-2025 جدول 4-1 (اتجاه واحد من 2:1) و\u2068lib/slab_two_way.dart\u2069',
  'engineering origin': 'أصل هندسي',
  'computed from your slope': 'محسوب من الميل اللي دخلته',
  'your input': 'مدخلك',
  'computed from the opening you entered': 'محسوب من الفتحة اللي دخلتها',
  'engineering origin (merge tolerance)': 'أصل هندسي (سماحية الدمج)',
  'The grid is turned {0} deg, parallel to one of the plot\'s own edges: {1} columns. Every edge of this plot runs on the two axes, so there was no other direction to try.': 'الشبكة مدورة {0} درجة، موازية لحافة من حواف قطعة الأرض نفسها: {1} عمود. وكل حواف الأرض دي على المحورين، فمفيش اتجاه تاني يتجرب.',
  'The grid is turned {0} deg, parallel to one of the plot\'s own edges: {1} columns. The next orientation tried ({2} deg) would need {3}.': 'الشبكة مدورة {0} درجة، موازية لحافة من حواف قطعة الأرض نفسها: {1} عمود. والاتجاه التالي اللي اتجرب ({2} درجة) كان هيتطلب {3}.',
  'One bay fewer across the {0} m direction would put the span at {1} m, and the {2} mm slab would carry that grid: its short span still fits the equation. It is not used because the clause behind the slab thickness covers spans under {3} m, so a {1} m bay would need a deflection calculation, and this module does not size panels outside that clause. The span is allowed by the code; it is this engine that stops there. That is why this grid has {4} bays across that direction and not {5}.': 'باكية أقل في اتجاه {0} م كانت هتخلي البحر {1} م، والبلاطة {2} مم كانت هتشيل الشبكة دي: بحرها القصير لسه مطابق للمعادلة. ومش مستخدمة لأن البند اللي ورا سمك البلاطة بيغطي بحور أقل من {3} م، فباكية {1} م كانت هتحتاج حساب ترخيم، والموديول ده مابيحجمش بلاطات بره البند ده. والكود بيسمح بالبحر ده؛ والمحرك ده هو اللي بيوقف عنده. وعشان كده الشبكة دي فيها {4} باكية في الاتجاه ده ومش {5}.',
  '{0} column(s) were put back along the boundary after the merge, so no edge beam is left spanning more than a bay. Each one sits in the middle of a run that the spacing rule had emptied, and is clear of both ends by the {1} m limit.': 'اترجع {0} عمود على الحدود بعد الدمج، فمفيش كمرة حافة سايبة بحر أطول من باكية. وكل واحد منهم قاعد في نص مسافة قاعدة المسافات كانت فضتها، وبعيد عن الطرفين بحد {1} م.',
  'Along the boundary between {0} m and {1} m from the corner, the two columns left are {2} m apart, more than the {3} m bay: the column that stood between them was merged out by the spacing rule. That edge beam is longer than a bay and needs its own check.': 'على الحد بين {0} م و{1} م من الركن، العمودين اللي فاضلين بينهم {2} م، أكتر من الباكية {3} م: والعمود اللي كان واقف بينهم اتشال بالدمج في قاعدة المسافات. وكمرة الحافة دي أطول من باكية ومحتاجة فحصها.',
  'Column {0} carries {1} m2. It stands where the boundary needs a support, not to carry floor.': 'العمود {0} بيشيل {1} م². وهو واقف حيث الحد محتاج ركيزة، مش عشان يشيل بلاط.',
  'Two columns are {0} m apart, under the {1} m the footings need: {2}.':
      'فيه عمودين بينهم {0} م، أقل من {1} م اللي القواعد محتاجاها: {2}.',
  'Panel at bay {0}-{1} needs {2} mm of slab against the {3} mm entered.': 'البلاطة عند الباكية {0}-{1} محتاجة {2} مم بلاطة مقابل {3} مم اللي اتكتبت.',
  'engineering origin (edge beam within a bay)':
      'أصل هندسي (كمرة الحافة في حدود باكية)',

  // The labels the merged page prints: two source lines the engine builds at
  // the span limit and at the a/divisor floor, and the clause the floor names.
  'cl 6-2-1-2-1 item 3 (p.6-4)': 'cl 6-2-1-2-1 فقرة 3 (ص.6-4)',
  'cl. 4-3-1-3-2, p. 4-66: spans under 6 m':
      'بند 4-3-1-3-2، ص. 4-66: بحور أقل من 6 م',
  'cl. 4-3-1-3-2, p. 4-66 (Eq 4-82) and cl. 6-2-1-3-2 (p.6-6 and p.6-8, a/35..45)': 'بند 4-3-1-3-2، ص. 4-66 (معادلة 4-82) وبند 6-2-1-3-2 (ص.6-6 وص.6-8، a/35..45)',
  // The site screen: the labels an Arabic reader still saw in English.
  'COLUMN GRID FROM THE PLOT': 'شبكة أعمدة من قطعة الأرض',
  'AN OPENING, IF THERE IS ONE': 'فتحة، لو فيه',
  'optional': 'اختياري',
  'Opening from x': 'الفتحة من x',
  'Opening from y': 'الفتحة من y',
  'Opening width': 'عرض الفتحة',
  'Opening depth': 'عمق الفتحة',
  'Rigid frame': 'إطار جاسئ',
  'One bay, monolithic joint': 'باكية واحدة، وصلة صلبة',
  'Standalone rigid frame': 'الإطار الجاسئ المستقل',
  'ONE BAY / ONE STOREY / MONOLITHIC JOINT':
      'باكية واحدة / دور واحد / وصلة مونوليث',
  'FRAME': 'الإطار',
  'Bay L': 'البحر L',
  'Height h': 'الارتفاع h',
  'Beam b': 'عرض الكمرة b',
  'Beam h': 'عمق الكمرة h',
  'Column b': 'عرض العمود b',
  'Column c2': 'عمق العمود c2',
  'THE JOINT, 6-6': 'الوصلة، بند 6-6',
  'Confined faces': 'الأوجه المحيطة',
  'Four': 'أربعة',
  'Three': 'تلاتة',
  'Other': 'غير كده',
  'Column runs on': 'العمود مستمر',
  'Top storey': 'سطح نهائي',
  'Beam top bar': 'سيخ الكمرة العلوي',
  'Column bar': 'سيخ العمود',
  'THE FRAME IT SOLVES': 'الإطار اللي بيحله',
  'Beam hogging, at the face': 'عزم سالب في الكمرة، عند الوش',
  'Beam sagging, midspan': 'عزم موجب في الكمرة، عند المنتصف',
  'Column moment, top': 'عزم العمود، أعلى',
  'Column moment, base': 'عزم العمود، القاعدة',
  'Column shear, Q_uCol': 'قص العمود Q_uCol',
  'Column axial': 'القوة المحورية في العمود',
  'Sway': 'الإزاحة الأفقية',
  'THE JOINT, EQ [6-58]': 'الوصلة، معادلة \u2066[6-58]\u2069',
  'b_j': 'b_j',
  'A_j = b_j c2': 'A_j = b_j·c2',
  'k_j, table 6-15': 'k_j، جدول 6-15',
  'Demand over capacity': 'الطلب على القدرة',
  'THE CAGE, CONTINUOUS': 'الحديد المستمر',
  'Beam bar L_d, eta 1.30': 'طول التطوير L_d، بمعامل 1.30',
  'After A_s req / A_s prov': 'بعد نسبة الحديد المطلوب/الموجود',
  'Offered through the joint': 'المتاح في الوصلة',
  'Column bar L_d': 'طول التطوير لسيخ العمود',
  'Offered into the beam': 'المتاح جوه الكمرة',
  'Column depth that would work': 'عمق العمود اللي يكفي',
  'Largest bar that works': 'أكبر قطر يشتغل',
  'WORKING': 'شغال',
  'f_cu': 'fcu',
  'fcu': 'fcu',
  'fy': 'fy',
  'Nothing on this sheet is a design until these are entered.':
      'مفيش حاجة على الشيت ده تعتبر تصميم قبل ما تدخل القيم دي.',
  'footing haunch thickness': 'شطفة القاعدة',
  'allowable bearing pressure (table 3-16 is refused)':
      'ضغط التحمل المسموح، وجدول ⁦3-16⁩ مرفوض',
  'Cover': 'الغطاء',
  'Beam bottom bar': 'سيخ الكمرة السفلي',
  'Stirrup': 'الكانة',
  'Bars per face': 'أسياخ في الوش',
  'Bars per side': 'أسياخ في الجنب',
  'THE COLUMN': 'العمود',
  'Moment it carries at this axial': 'العزم اللي بيشيله عند الحمل ده',
  'Axial it carries at this moment': 'الحمل المحوري اللي بيشيله عند العزم ده',
  'One more bar a face gives': 'سيخ زيادة في كل وش بيدي',
  'Cover, 2 phi minimum': 'الغطاء: الحد الأدنى ضعف قطر السيخ (2φ)',
  'Met': 'مستوفي',
  'Short': 'أقل من المطلوب',
  'Inputs missing': 'مدخلات ناقصة',
  'Nothing below is computed until they are numbers above zero.':
      'مفيش حاجة تحت بتتحسب لحد ما تبقى أرقام أكبر من صفر.',
  'INVALID INPUT': 'مدخلات ناقصة',
  'INPUT BLOCKED': 'مدخلات ناقصة',
  // The other two states of the same pill: without these an Arabic app
  // printed PARTIAL and NO ELEMENTS in Latin beside an Arabic title.
  'PARTIAL': 'جزئي',
  'NO ELEMENTS': 'مفيش عناصر',
  'CURRENT': 'الحالي',
  'not entered: {0}. The panels are not designed until they are.':
      'مش متسجل: {0}. البلاطات مش هتتصمم غير لما تتكتب.',
  'Not computed: the project has not set {0}. Enter them on the cover and inputs card; nothing on this sheet is a design until you do.': 'مش محسوب: المشروع مش كاتب {0}. اكتبهم في كارت الغطاء والمدخلات؛ مفيش حاجة على الشيت ده تصميم قبل كده.',
  'today {0}': 'النهاردة {0}',
  'yesterday {0}': 'امبارح {0}',
  '{0} days ago': 'من {0} يوم',
  '{0}/{1}/{2}': '{0}/{1}/{2}',
  'am': 'ص',
  'pm': 'م',
  'PROJECTS · {0} saved': 'المشاريع · {0} محفوظ',
  'With a 90 degree hook': 'بركنة 90°',
  'Bend diameter, table 4-7': 'قطر الانحناء الداخلي، جدول 4-7',
  'Bar end, 150 mm from the axis': 'نهاية السيخ، 150 مم من المحور',
  'The chain now gives {0} a load of {1} kN, and this footing was designed on {2} kN. {3} of {4} rows are designed on less than the chain gives them.': 'السلسلة بقت بتدي {0} حمل {1} كN، والقاعدة دي متصممة على {2} كN. {3} من {4} صفوف متصممة على أقل من اللي السلسلة بتديه.',
  'That is {0} kN/m on every exterior beam line, and the beams, the frame and the load chain all read this one number.': 'ده {0} كN/م على كل خط كمرة خارجي، والكمرات والإطار وسلسلة الأحمال كلهم بيقرأوا الرقم الواحد ده.',
  "On, the load chain carries every footing through this many piles at this capacity and shows each pile's share. Off, the footings bear on the soil directly.": 'لما يكون مفعل، سلسلة الأحمال بتعدي كل قاعدة على العدد ده من الخوازيق بالقدرة دي وبتعرض نصيب كل خازوق. ولما يكون مقفول، القواعد بتستند على التربة مباشرة.',
  'BRACED OR NOT - cl 6-4-2': 'مقيد ولا غير مقيد، بند ⁦6-4-2⁩',
  'braced': 'مقيد',
  'not braced': 'غير مقيد',
  "The clause asks for these five. The code cannot check any of them from the model, so each is yours to confirm, and the wording is the clause's own. Until all five are confirmed the column is designed on the unbraced limits (the longer of the two).":
      'البند بيطلب الخمسة دول. الكود مش قادر يتحقق من ولا واحد فيهم من الموديل، '
      'فكل واحد تأكيدك انت، والنص هو نص البند نفسه. ولحد ما الخمسة يتأكدوا، '
      'العمود بيتصمم على حدود غير المقيد (الأطول).',
  'no condition confirmed - unbraced limits': 'مفيش شرط متأكد، حدود غير المقيد',
  'still open: {0}': 'لسه مفتوح: {0}',
  'all five confirmed - braced limits': 'الخمسة متأكدين، حدود المقيد',
  'Seismic frame? cl 6-8-2-2-2': 'إطار زلزالي؟ بند ⁦6-8-2-2-2⁩',
  'Seismic frame? cl 6-8-2-2-3': 'إطار زلزالي؟ بند ⁦6-8-2-2-3⁩',
  'Stated as seismic, and the rows carry it: cl 6-8-2-2-3, p.6-84 '
          'asks s0 = {0} mm ({1}), the tightest of the list, on {2}, '
          'over a critical region reaching {3} mm from each beam face '
          '(cl 6-8-2, p.6-80: a sixth of the clear height, the largest '
          'section dimension, or 500, whichever is largest); elsewhere '
          '2 s0 = {4} mm capped at 200. The ordinary 15 phi / 100 mm at '
          'the ends is not used while this is set.':
      'متقال إنه زلزالي، والسطور بتحمل القاعدة دي: بند ⁦6-8-2-2-3⁩ ص.⁦6-84⁩ '
      'بيطلب s₀ = {0} مم ({1})، الأصغر في القائمة، على {2}، على منطقة '
      'حرجة بتمتد {3} مم من كل وجه كمرة (بند ⁦6-8-2⁩ ص.⁦6-80⁩: سدس الارتفاع '
      'الصافي، أو أكبر بعد للقطاع، أو 500 — الأكبر)، وباقي الارتفاع '
      '2s₀ = {4} مم بحد 200. القاعدة العادية (15 × القطر / 100 عند '
      'الأطراف) مش مستخدمة طول ما الحالة دي مضبوطة.',
  'Stated as seismic, and there is no column in the list to take s0 from: '
          'cl 6-8-2-2-3, p.6-84 sets s0 on a column\'s ties, and a list with '
          'no column has no tie to set it on. Nothing on this screen is '
          'designed, so nothing is claimed either way.':
      'متقال إنه زلزالي، ومفيش عمود في القائمة آخد منه s₀: بند ⁦6-8-2-2-3⁩ '
      'ص.⁦6-84⁩ بيحدد s₀ على كانات عمود، وقائمة مفيهاش عمود مفيهاش كانة '
      'يتحط عليها. مفيش حاجة على الشاشة دي متصممة، فمفيش حاجة بتدعى في '
      'الاتجاهين.',
  'Stated as not seismic: cl 6-8-2-2-3 does not apply, and the '
          'ordinary stirrup spacing on these rows is the rule. A column that '
          'later joins a seismic frame needs s0, which this app computes as '
          'soon as there is a column to compute it on.':
      'متقال إنه مش زلزالي: بند ⁦6-8-2-2-3⁩ مش واجب، والتباعد العادي المطبوع هو '
      'القاعدة. أي عمود يدخل إطار زلزالي بعد كده محتاج s₀، والتطبيق '
      'مابيحسبهاش.',
  'Seismic confinement is not implemented: cl 6-8-2-2-3, p.6-84 asks '
          'for s0 in the critical region, and the app has no way to say a '
          'column is in a seismic frame. The stirrup spacing on these rows is '
          'the ordinary rule, not that one.':
      'الكانات الزلزالية مش منفّذة: بند ⁦6-8-2-2-3⁩ ص.⁦6-84⁩ بيطلب s₀ في المنطقة '
      'الحرجة، ومحدش قال إن الأعمدة دي في إطار زلزالي ولا لأ. التباعد '
      'المطبوع في السطور دي هو القاعدة العادية، مش القاعدة دي.',

  'SEISMIC DETAIL - cl 6-8-2': 'تفصيل الزلازل — بند ⁦6-8-2⁩',
  'GENERAL - cl 6-8-1-3': 'اشتراطات عامة — بند ⁦6-8-1-3⁩',
  'These hold every element of a seismic system, not this column alone. They are not what the ductility grade asks for, and they stand whether it is limited or adequate.':
      'الاشتراطات دي على كل عنصر في النظام المقاوم للزلازل، مش على العمود ده '
      'لوحده. وهي مش اللي درجة المطاولية بتطلبه، وواجبة سواء الدرجة محدودة '
      'ولا كافية.',
  'pass': 'مطابق',
  'fail': 'مخالف',
  'not read': 'مش مقروء',
  'preferred': 'مفضل',
  'NOT READ': 'مش مقروء',
  'NOT STATED': 'مش متقال',
  'Stated as seismic: the rows carry s0 of cl 6-8-2-2-3, p.6-84, and the frame ductility grade is not stated, so which clause they are held to is not decided. The seismic screen is where the grade is set.':
      'متقال إنه زلزالي: السطور بتحمل s₀ من بند ⁦6-8-2-2-3⁩ ص.⁦6-84⁩، ودرجة '
      'المطاولية للإطار مش متقالة، فال بند اللي بيتحاسبوا عليه مش محسوم. '
      'شاشة الزلازل هي اللي بتتحدد فيها الدرجة.',
  'Stated as seismic, grade limited: the rows carry s0 of cl 6-8-2-2-3, p.6-84, and the DETAIL tab carries one row per requirement of that clause.':
      'متقال إنه زلزالي، والدرجة محدودة: السطور بتحمل s₀ من بند ⁦6-8-2-2-3⁩ '
      'ص.⁦6-84⁩، وتبويب التفصيل فيه سطر لكل اشتراط في البند ده.',
  'Stated as seismic, grade adequate: the rows carry s0 of cl 6-8-2-2-3 as the tighter of the two, and the DETAIL tab holds the column to cl 6-8-2-3-2, p.6-87 - the clause the frame R = 7.0 is for.':
      'متقال إنه زلزالي، والدرجة كافية: السطور بتحمل s₀ من بند ⁦6-8-2-2-3⁩ '
      'كأشد الاثنين، وتبويب التفصيل بيحاسب العمود على بند ⁦6-8-2-3-2⁩ ص.⁦6-87⁩ — '
      'البند اللي معامل رد الفعل R = 7.0 للإطار بسببه.',
  'Stated as seismic, grade below limited: neither column clause applies, and cl 6-8-2-1, p.6-81 takes 85 per cent of the limited grade R. The DETAIL tab says so row by row.':
      'متقال إنه زلزالي، والدرجة أقل من المحدودة: ولا واحد من بندي الأعمدة '
      'واجب، وبند ⁦6-8-2-1⁩ ص.⁦6-81⁩ بياخد 85٪ من معامل R بتاع المطاولية '
      'المحدودة. تبويب التفصيل بيقول ده سطر سطر.',
  'Stated as not seismic: cl 6-8-2-2-3 does not apply, and the ordinary stirrup spacing on these rows is the rule.':
      'متقال إنه مش زلزالي: بند ⁦6-8-2-2-3⁩ مش واجب، والتباعد العادي للكانات '
      'في السطور دي هو القاعدة.',
  'Nobody has said whether these columns are in a seismic frame: the ordinary stirrup spacing is the rule on these rows, and neither column clause is claimed.':
      'محدش قال إن الأعمدة دي في إطار زلزالي ولا لأ: التباعد العادي للكانات هو '
      'القاعدة في السطور دي، ولا واحد من بندي الأعمدة مدعى.',
  'seismic': 'زلزالي',
  'not seismic': 'مش زلزالي',
  'not stated': 'مش متقال',
  "Nobody said, so the critical-region spacing is not claimed. This is not the same as \"not seismic\".":
      'محدش قال، فالتباعد في المنطقة الحرجة مش مدعى. وده مش زي «مش زلزالي»: '
      'التانية إجابة والأولى سؤال محدش جاوبه.',
  "Stated as not seismic: the critical-region spacing does not apply, and the ordinary shear spacing is the one on the row.": 'متقال إنها مش زلزالية: تباعد المنطقة الحرجة مش واجب، وتباعد القص العادي هو اللي في الصف.',
  "Stated as seismic: the first link 50 mm from the support face, and the critical-region spacing is the least of h/4, 8 d_b, 24 d_s and 200 mm.":
      'متقال إنها زلزالية: أول كناة 50 مم من وجه الركيزة، وتباعد المنطقة الحرجة أقل من '
      'h/4 و8d_b و24d_s و200 مم.',
  'Seismic system': 'النظام الزلزالي',
  '1 seismic · 2 not · empty = not stated':
      '1 زلزالي · 2 مش زلزالي · فاضي = مش متقال',
  'No walls yet': 'لسه مفيش حوائط',
  // The seismic page: the zone, the spectrum, the period, the base shear and
  // the chain between them. The engine's own sentences are Arabic already and
  // are printed as they come; these are the page's own labels.
  'the code refuses': 'الكود بيرفض',
  'not entered yet': 'لسه مدخلتش',
  'computed': 'محسوب',
  'not implemented': 'مش منفّذ',
  'applied': 'مطبق',
  'partly implemented': 'جزئي',
  'THE DETAILING THE GRADE ASKS FOR': 'التفصيل اللي الدرجة بتطلبه',
  'the grade and its detailing agree': 'الدرجة وتفصيلها متفقين',
  '{0} selected, and its detailing is not in the build':
      '«{0}» مختارة، وتفصيلها مش موجود في البرنامج',
  '{0}: {1} of {2} requirements met':
      '«{0}»: {1} من {2} اشتراط مطبق — 7.0 مش متاح لحد ما الاشتراطات تتطبق',
  'R, and why it is this number': 'R وليه الرقم ده',
  'Where the period comes from': 'مصدر الزمن الدوري',
  'The period is either the code formula (B-1) or one from an analysis, and the two give different T₁: 5.0 and 7.0 on R are not the only place a wrong T₁ hides. Nothing is computed until the source is chosen.': 'الزمن الدوري يا من معادلة الكود (B-1) يا من تحليل، والاتنين بيدوا T₁ مختلف. مفيش رقم بيتحسب لحد ما المصدر يتحدد.',
  'the height': 'الارتفاع',
  'the dead load': 'الحمل الدائم',
  'the live load': 'الحمل الحي',
  ' and ': ' و',
  'The storeys and their loads': 'أدوار المبنى بأحمالها',
  'Storey {0} is started and its {1} is not entered.':
      'الدور {0} مبدوء و{1} مش مدخل.',
  'Seismic': 'الزلازل',
  'The chapter does not permit this building or this method':
      'الباب مش بيسمح بالمبنى ده ولا بالطريقة دي',
  'A question above is still open, so nothing under it ran':
      'سؤال فوق لسه مفتوح، فمفيش حاجة تحته اتحسبت',
  'A check the chapter requires does not pass': 'فحص بيطلبه الباب مش ناجح',
  'Every number below names its clause and its page':
      'كل رقم تحت مكتوب معاه بنده وصفحته',
  'SEISMIC': 'الزلازل',
  'Next: {0} — {1} {2}': 'التالي: {0} — {1} {2}',
  'Next: {0} — {1}': 'التالي: {0} — {1}',
  'The chain is complete and a check below does not pass':
      'المسار كامل والفحص اللي تحت مش ناجح',
  'The chain is complete: zone, spectrum, period, shear':
      'المسار كامل من المنطقة للقص',
  'The place, table (8-2-b)': 'المكان',
  'a_g from the map, figure 8-1': 'a_g من الخريطة، شكل (8-1)',
  'The spectrum type': 'نوع الطيف',
  'The soil class, table (8-3)': 'فئة التربة، جدول (8-3)',
  'Within 40 km of the Mediterranean': 'داخل 40 كم من البحر المتوسط',
  'South of Safaga, within 40 km': 'جنوب سفاجا، داخل 40 كم',
  'Importance group, table (8-9)': 'مجموعة الأهمية، جدول (8-9)',
  'The use, table (8-7)': 'نوع المنشأ، جدول (8-7)',
  'Residential': 'سكني',
  'General': 'عام',
  'Long-term loads': 'أحمال طويلة المدى',
  'The system, table (8-8)': 'النظام الإنشائي، جدول (8-8)',
  'Ductility, 6-8-2-1': 'المطاولة، 6-8-2-1',
  'Every item of this grade is applied in this build.':
      'كل بنود المطاولة دي مطبقة في النسخة دي.',
  '{0} of {1} items are still open.': '{0} من {1} بند لسه مفتوح.',
  'Adequate': 'كافية',
  '{0} N/mm² is not a grade the code prints: its steel rows are 240, 360, 400, 420 and 500, and the joint hoop row is printed at 420 and at 500 and nowhere between. Change the grade in the project\'s materials.': '{0} N/mm² مش درجة يطبعها الكود: صفوف الحديد فيه 240 و360 و400 و420 و500، وصف كانات الوصلة مطبوع عند 420 وعند 500 ومفيش صف بينهم. غيّر الدرجة من مواد المشروع.',
  'Set it above, 6-8-2-1: Ductility.':
      'تحدده من المدخلات فوق، بند 6-8-2-1: درجة المطاولة.',
  'Limited': 'محدودة',
  'Below the limited rules': 'أقل من المحدودة',
  'Foundations, footings and piles are not designed for this: no seismic case '
          'reaches them, so their design carries gravity alone. The detail is in '
          'the list below.':
      'الأساسات والقواعد والخوازيق مش واخدة زلزال: مفيش حالة زلزالية واصلة لهم، '
      'فتصميمهم على الجاذبية بس. التفصيل في القائمة اللي تحت.',
  'A flat slab inside the system': 'بلاطة مسطحة داخل النظام',
  'Regular in plan, 8-6-3-2': 'منتظم في المسقط الأفقي، 8-6-3-2',
  'Regular in elevation, 8-6-3-3': 'منتظم في المسقط الرأسي، 8-6-3-3',
  'Plan length, L, along the force': 'طول المسقط L في اتجاه القوة',
  'Plan width, B, the resisting lever': 'عرض المسقط B، ذراع المقاومة',
  'The code formula (B-1)': 'معادلة الكود (B-1)',
  'An analysis': 'تحليل',
  'The period from the analysis': 'الزمن الدوري من التحليل',
  'The participating mass ratio': 'نسبة الكتلة المشاركة',
  'Base isolated or damped': 'عزل قاعدي أو مخمدات',
  'Elements fixed so they cannot move': 'عناصر مثبتة ما تقدرش تتحرك',
  'Friction coefficient, mu': 'معامل الاحتكاك μ',
  'Required overturning factor': 'معامل الانقلاب المطلوب',
  'Required sliding factor': 'معامل الانزلاق المطلوب',
  'The storey drift, 8-8-3-2': 'الحركة النسبية للدور، 8-8-3-2',
  'Overturning, 8-8-2-4': 'الانقلاب، 8-8-2-4',
  'Sliding, 8-8-2-4': 'الانزلاق، 8-8-2-4',
  'The zone': 'المنطقة',
  'The floor of 8-4-2-1-4 applies: a_g is not below 0.15 g':
      'أرضية 8-4-2-1-4 شغالة: a_g مش أقل من 0.15 g',
  'The spectrum factors': 'معاملات الطيف',
  'class': 'فئة',
  'The period T₁': 'الزمن الدوري T₁',
  'From (B-1): C_t × H^0.75, H from the top of the foundation':
      'من (B-1): C_t × H^0.75، وH من سطح الأساس',
  'From the analysis, under the 1.2 × (B-1) cap':
      'من التحليل، تحت سقف 1.2 × (B-1)',
  'The design spectrum S_d(T₁)': 'الطيف التصميمي S_d(T₁)',
  'Equation ({0}), and the 0.20 a_g γ_I floor governs it':
      'المعادلة ({0})، والأرضية 0.20 a_g γ_I هي الحاكمة',
  'Equation ({0})': 'المعادلة ({0})',
  'λ, the effective mass factor': 'λ، معامل الكتلة الفعالة',
  'The seismic weight W': 'الوزن الزلزالي W',
  'The base shear F_b': 'القص القاعدي F_b',
  'The storey forces': 'قوى الأدوار',
  'The stability coefficient θ': 'الاستقرار θ',
  'Storey': 'الدور',
  'The design base shear': 'القص القاعدي التصميمي',
  'R for the foundation': 'R للأساس',
  'A pile takes {0}': 'الخازوق بياخد {0}',
  'The other type at T₁': 'النوع التاني عند T₁',
  'A coastal site is run on both types and the worse one governs':
      'الموقع الساحلي بيتحسب بالنوعين والحاكم هو الأسوأ',
  'The accidental eccentricity': 'اللامركزية العارضة',
  'e_ai = 0.05 L · the top storey carries M_ti = {0} kN·m':
      'e_ai = 0.05 L · الدور الأخير عليه M_ti = {0} ك.ن.م',
  'The design drift d_r': 'الإزاحة التصميمية d_r',
  'The elastic drift is not entered': 'الإزاحة المرنة مش مدخلة',
  '0.7 R d_e · the limit is {0} mm': '0.7 R d_e · والحد {0} مم',
  'θ ≤ 0.10: the second-order effects are neglected':
      'θ ≤ 0.10: التأثيرات من الدرجة التانية تهمل',
  '0.10 ≤ θ ≤ 0.20: the forces are multiplied by 1/(1-θ)':
      '0.10 ≤ θ ≤ 0.20: القوى مضروبة في 1/(1−θ)',
  '0.20 < θ ≤ 0.30: a P-Delta analysis is required':
      '0.20 < θ ≤ 0.30: تحليل (P-Δ) مطلوب',
  'θ > 0.30: not permitted': 'θ > 0.30: غير مسموح',
  'Base shear': 'القص القاعدي',
  'Spectrum': 'الطيف',
  'Period': 'الزمن',
  'Stability': 'الاستقرار',
  'THE ANSWER': 'الإجابة',
  'Level': 'الدور',
  'not chosen': 'مش متحدد',
  'not in the table': 'مش في الجدول',
  'zone': 'منطقة',
  'Pick a place': 'اختار المكان',
  'Change': 'تغيير',
  'Clear': 'مسح',
  'Table (8-2-b) p.119: the zone of each place':
      'جدول (8-2-b) p.119: منطقة كل مكان',
  'Search a governorate or a city': 'دور على محافظة أو مدينة',
  'not entered': 'مش مدخل',
  'Regular': 'منتظم',
  'Irregular': 'غير منتظم',
  'Height of the storey': 'ارتفاع الدور',
  'Dead load of the storey': 'الحمل الدائم للدور',
  'Live load of the storey': 'الحمل الحي للدور',
  'Elastic drift from the analysis': 'الإزاحة المرنة من التحليل',
  'Another storey': 'دور تاني',
  'WHAT IS STILL MISSING': 'اللي لسه ناقص',
  'THE CHAIN, STEP BY STEP': 'المسار، خطوة بخطوة',
  'THE STOREYS': 'الأدوار',
  'THE CHECKS': 'الفحوص',
  'ASSUMPTIONS ON THE RECORD': 'افتراضات مسجلة',
  'THE SITE AND THE GROUND': 'الموقع والأرض',
  'THE BUILDING': 'المبنى',
  'THE STOREYS AND THE PLAN': 'الأدوار والمسقط',
  'THE PERIOD': 'الزمن الدوري',
  'THE CHECKS AND THE FACTORS': 'الفحوص والمعاملات',
  'WHAT THE PAGE DOES NOT DO': 'اللي الصفحة دي مش بتعمله',
  'EVERY TIME': 'كل مرة',
  'Seismic actions on the foundations': 'القوى الزلزالية على الأساسات',
  'No seismic force reaches a footing, a combined footing or a pile cap: the loads engine carries no seismic case, so those elements are designed on gravity alone. The combination exists in the engine and nothing feeds it.': 'مفيش قوة زلزالية بتوصل لقاعدة ولا قاعدة مشتركة ولا هامة خوازيق: محرك الأحمال مافيهوش حالة زلزالية، فالعناصر دي بتتصمم على الجاذبية بس. التركيبة موجودة في المحرك ومفيش حاجة بتغذيها.',
  'The vertical spectrum': 'الطيف الرأسي',
  'The vertical spectrum has its own table, T_C 0.15 s and a factor of 3.0 against the horizontal 0.25-0.6 and 2.5. It is not computed on this page.': 'الطيف الرأسي له جدوله الخاص: T_C = 0.15 ث ومعامل 3.0 مقابل 0.25–0.6 و2.5 للأفقي. مش بيتحسب في الصفحة دي.',
  'The multimodal method': 'التحليل متعدد الأنماط',
  'An irregular building is refused above, and the method the chapter sends it to is not implemented, so it gets no base shear here.': 'المبنى غير المنتظم مرفوض فوق، والطريقة اللي الباب بيحوله لها مش منفّذة، فمفيش قص قاعدي ليه هنا.',
  'The P-Delta analysis': 'تحليل (P-Δ)',
  'When 0.20 < theta <= 0.30 the chapter asks for a second-order analysis. The module has P_tot and V_tot per storey; the second-order displacement is what is missing.': 'لما 0.20 < θ ≤ 0.30 الباب بيطلب تحليل من الدرجة التانية. الموديول عنده P_tot وV_tot لكل دور، والناقص هو الإزاحة من الدرجة التانية.',
  'The elastic drift': 'الإزاحة المرنة',
  'The module runs no analysis: d_e per storey is the engineer\'s number from his own model, and without it there is no theta and no drift check.': 'الموديول مابيشغلش تحليل: الإزاحة المرنة d_e لكل دور رقم المهندس من موديله، ومن غيرها مفيش θ ولا فحص إزاحة.',
  'The map of figure 8-1': 'خريطة شكل (8-1)',
  'The contours are not digitised. A place table (8-2-b) does not name needs a_g typed from the map.': 'الكنتورات مش مرقمنة. المكان اللي جدول (8-2-b) مابيسميهوش محتاج a_g مكتوبة من الخريطة.',
  'The element actions': 'قوى العناصر',
  'The column moments, the joint capacity and the two directions are in the engine and on no screen yet.': 'عزوم الأعمدة وسعة الوصلة والاتجاهين موجودين في المحرك ومفيش شاشة بتعرضهم لسه.',
  'Plan length L is not entered, so e_ai and the torsional moment of every storey are not computed.':
      'طول المسقط L مش مدخل، فe_ai وعزم اللي لكل دور مش محسوبين.',
  'Zone to the base shear': 'من المنطقة للقص القاعدي',

  'Equation (8-16): S_d λ W, with S_d in g and no second division by g':
      'المعادلة (8-16): S_d λ W، وS_d بg فمفيش قسمة تانية على g',
  'Equation (8-18): the distribution adds up to the base shear':
      'المعادلة (8-18): التوزيع بيجمع للقص القاعدي',
  'Table (8-7) p.134: D in full plus ψ_EI of L, storey by storey':
      'جدول (8-7) p.134: D كامل زائد ψ_EI من L، دور بدور',
  'ECP 201 · chapter 8': 'كود 201 · الباب 8',
  'Stopped here: {0} — {1} {2}': 'وقفت هنا: {0} — {1} {2}',
  'Stopped here: {0} — {1}': 'وقفت هنا: {0} — {1}',
  'WHAT THE CODE REFUSES': 'اللي الكود بيرفضه',
  'a_g': '‏a_g',
  'Table (8-2-b) p.119': 'جدول (8-2-b) p.119',
  'Table (8-2-a) p.116': 'جدول (8-2-a) p.116',
  'T_B {0} · T_D {1} · γ_I {2} · ν {3} · R {4}':
      'T_B {0} · T_D {1} · γ_I {2} · ν {3} · R {4}',
  'The storey drift': 'الحركة النسبية للدور',
  'Overturning': 'الانقلاب',
  'Sliding': 'الانزلاق',
  '{0}: the floor of clause 8-4-2-1-4, a_g is not below it':
      '{0}: أرضية البند 8-4-2-1-4، وa_g مش أقل منها',
  '{0} {1} · {2}{3}': '{0} {1} · {2}{3}',
  '{0} · the top storey carries {1}': '{0} · والدور الأخير عليه {1}',
  '{0} · the limit is {1}': '{0} · والحد {1}',
  'Equation {0}': 'المعادلة {0}',
  'Equation {0}: S_d λ W, with S_d in g and no second division by g':
      'المعادلة {0}: S_d λ W، وS_d بg فمفيش قسمة تانية على g',
  'Equation {0}: the distribution adds up to the base shear':
      'المعادلة {0}: التوزيع بيجمع للقص القاعدي',
  'Response factor': 'معامل الاستجابة',
  'Foundation factor': 'معامل الأساس',
  'θ ≤ 0.10, so no 1/(1-θ) applies: the design shear is F_b':
      'θ ≤ 0.10 فمفيش 1/(1−θ): القص التصميمي هو F_b',
  'Every seismic force multiplied by 1/(1-θ) = {0}':
      'كل قوة زلزالية مضروبة في 1/(1−θ) = {0}',
  'Type 1, the whole country': 'نوع 1 — البلد كله',
  'Type 2, the coast': 'نوع 2 — الساحل',
  'The numbers the project already holds': 'الأرقام اللي المشروع شايلها',
  'The storey heights, the plan and the loads are typed here, not read from the project. The model carries the floors and their heights, and the loads are areal, so a storey weight is not in it: reading a half-built model would put a number on the page that nobody chose.': 'ارتفاعات الأدوار والمسقط والأحمال بتتكتب هنا، مش بتتقرأ من المشروع. الموديل شايل عدد الأدوار وارتفاعاتها، والأحمال مساحية، فوزن الدور مش موجود فيه: القراءة من موديل نصه مبني بتحط رقم محدش اختاره.',
  // Table (7-1) is a list of Egyptian sites, and the picker draws it on a
  // sheet: a name that stays in English there is the one English line on an
  // Arabic screen, in a list of 22 of them.
  'Site, for the basic wind speed': 'الموقع، لسرعة الرياح الأساسية',
  'The site, from table (7-1)': 'الموقع، من جدول (7-1)',
  '{0} rows, each with the speed the table gives it':
      '{0} صفا، كل صف بسرعته من الجدول',
  'Search a site, or a speed': 'ابحث عن موقع أو سرعة',
  'No site in the table matches that.': 'لا يوجد موقع في الجدول يطابق ذلك.',
  'Marsa Matrouh': 'مرسى مطروح',
  'El Dabaa': 'الضبعة',
  'El Zafarana': 'الزعفرانة',
  'El Salloum': 'السلوم',
  'Ras Sedr': 'رأس سدر',
  'Ain Sokhna': 'العين السخنة',
  'Aswan': 'أسوان',
  'Assiut': 'أسيوط',
  'Hurghada': 'الغردقة',
  'Abu Sweir': 'أبو سوير',
  'Alexandria': 'الإسكندرية',
  'The coastal areas': 'المناطق الساحلية',
  'Cairo': 'القاهرة',
  'Dakhla': 'الداخلة',
  'Siwa': 'سيوة',
  'Luxor': 'الأقصر',
  'Minya': 'المنيا',
  'Fayoum': 'الفيوم',
  'Tanta': 'طنطا',
  'El Tahrir district': 'حي التحرير',
  'Damanhour': 'دمنهور',
  'Mansoura': 'المنصورة',
  'The ground topography, from table (7-2)': 'تضاريس الأرض، من جدول (7-2)',
  '{0} rows, each with the C_t it carries':
      '{0} صفا، كل صف بمعامل C_t الخاص به',
  'Search a row, by its name or its number': 'ابحث في الصفوف بالاسم أو بالرقم',
  'Nothing in the table matches that.': 'لا يوجد في الجدول ما يطابق ذلك.',
  'THE SITE': 'الموقع',
  'WHAT STOPS IT': 'الذي يوقفه',
  'Every number names the table it came from.':
      'كل رقم مذكور بجانبه الجدول الذي جاء منه.',
  'not yet': 'لسه',
  'Next: {0}. {1} inputs still to set.': 'التالي: {0}. وباقي {1} مدخل.',
  'Total force': 'القوة الكلية',
  'Nothing is missing.': 'لا يوجد ناقص.',

  'What is not set': 'اللي مش متحدد',
  'Not computed: {0} is not set': 'مش محسوب: {0} مش متحدد',
  'Not computed: {0} is not set, and {1} more':
      'مش محسوب: {0} مش متحدد، وفيه {1} كمان',
  'Not a code check: the 2025 print has no design clause for stairs':
      'مش فحص كود: طبعة 2025 ملهاش بند تصميم للسلالم',
  'Governing': 'الحاكم',
  'Bearing': 'التأسيس',
  'Size': 'المقاس',
  'q max / q allowable': 'أقصى ضغط / الضغط المسموح',
  '{0} of the four ratios are over 1.00; each is named in the sections below.':
      '{0} من النسب الأربع فوق 1.00؛ وكل نسبة مذكورة في الأقسام تحت.',
  'All four ratios are within 1.00, and each is named in the sections below.':
      'النسب الأربع كلها داخل 1.00، وكل نسبة مذكورة في الأقسام تحت.',
  '{0} alternates between {1} mm and {2} mm; the design did not settle on one section.':
      '{0} بيتردد بين {1} مم و{2} مم؛ التصميم ما استقرش على قطاع واحد.',
  'Designed for {0} storeys: {1} m at the ground floor, {2} m typical, cover {3} mm.':
      'محسوب على {0} أدوار: {1} م في الأرضي، و{2} م النموذجي، والغطاء {3} مم.',
  'Designed for {0} storeys: {1} m at the ground floor, {2} m typical; the cover card has no column cover entered, so none is shown.': 'محسوب على {0} أدوار: {1} م في الأرضي، و{2} م النموذجي؛ كارت الغطاء لسه مش مدخل غطاء العمود، فمفيش غطاء معروض.',

  '{0} checks are over their limit; every one of them is named below.':
      '{0} فحوصات فوق حدها، وكل واحد منها مذكور تحت.',
  'Nothing is over its limit; {0} could not be computed and are named below.':
      'مفيش حاجة فوق حدها؛ {0} ما اتحسبوش وكل واحد منهم مذكور تحت.',
  'Every check is within its limit, and every one is named below.':
      'كل الفحوصات جوه حدودها، وكل واحد منها مذكور تحت.',
  'مش مدخلة: {0}. No cap is scheduled: the capacity is q_cup ~ sqrt(fcu / gamma_c) and the steel is As ~ 1/fy, so a cap without its grades has no bars to count. Enter them on the pile cap screen.': 'مش مدخلة: ⁨{0}⁩. مفيش هامة خوازيق بتتجدول: قدرة التحمل q_cup ~ جذر(fcu / gamma_c) والحديد As ~ 1/fy، فهامة من غير رتبها مفيش حديد يتعد. تدخلهم من شاشة هامة الخوازيق.',
  'مش مدخلة: {0}. No combined footing is scheduled: its size comes from the soil report\'s bearing pressure and its steel from the two grades, and the project holds none of them for it yet.': 'مش مدخلة: ⁨{0}⁩. مفيش قاعدة مشتركة بتتجدول: مقاسها جاي من ضغط التحمل في تقرير الجسات وحديدها من الرتبتين، والمشروع لسه مش حامل ولا واحدة منهم.',
  'مش مدخلة: {0}.\nNo combined footing is designed. The bearing pressure is the soil report\'s and the project holds it once, on the footings screen; the two grades are the project\'s. A footing sized on an assumed pressure is an assumption a man builds from, so nothing is drawn until they are entered.': 'مش مدخلة: ⁨{0}⁩.\nمفيش قاعدة مشتركة متصممة. ضغط التحمل بتاع تقرير الجسات والمشروع حامله مرة واحدة على شاشة القواعد؛ والرتبتين بتوع المشروع. قاعدة متقاسة على ضغط مفترض هي افتراض بيتبني عليه، فمفيش حاجة بتترسم لحد ما تدخلهم.',
  'q allowable: entered by you — the soil report\'s value belongs here. f_cu, f_y: the project\'s. gamma_f 1.4, gamma_c 1.5: the code\'s, not yours to set.': 'ضغط التحمل المسموح: بتدخله إنت، وقيمة تقرير الجسات مكانها هنا. fcu و fy: بتوع المشروع. γf = 1.4 و γc = 1.5: بتوع الكود، مش من حقك تغيرها.',
  'مش مدخلة: {0}.\nNo pile cap is designed: the capacity is q_cup ~ sqrt(fcu / gamma_c) and the steel is As ~ 1/fy, so both grades are part of the design. Enter them on the slab screen with f_y, and the checks fill in.': 'مش مدخلة: ⁨{0}⁩.\nمفيش هامة خوازيق متصممة: قدرة التحمل q_cup ~ جذر(fcu / gamma_c) والحديد As ~ 1/fy، فالرتبتين جزء من التصميم. تدخلهم من شاشة البلاطة مع fy، والفحوص تتملي.',
  // The tools section. Every label on it, because it is the one page whose
  // whole content is words: a card whose subtitle stayed English in an Arabic
  // app would be the page half-translated in the place that is easiest to read.
  'Everything that helps work a number out, and is not the design of a member: the analysis, the loads that feed it, the checks and the charts.': 'كل اللي بيساعد في الحساب، ومش تصميم عنصر: التحليل، والأحمال اللي بتغذيه، والفحوصات، والرسومات.',
  'Analysis, loads, checks, charts': 'تحليل وأحمال وفحوصات ورسومات',
  'Structural analysis': 'التحليل الإنشائي',
  'The frame, solved and drawn, before anything is designed on it.':
      'الإطار محلول ومرسوم، قبل ما يتصمم عليه أي عنصر.',
  'Influence lines': 'خطوط التأثير',
  'Influence': 'خطوط التأثير',
  'Wind': 'الرياح',
  'Search': 'بحث',
  'wind': 'رياح',
  'Load chain': 'سلسلة الحمل',
  'Aggregate': 'الركام',
  'Levels': 'المناسيب',
  'Geotech': 'الجيوتقني',
  // The tools page's own lines and its entries' subtitles.
  'Everything that helps work a number out, and is not the design of a member.':
      'كل اللي بيساعد في الحساب، ومش تصميم عنصر.',
  'N, Q, M at a section, and the unit-load line':
      'قوة محورية وقص وعزم عند مقطع، وخط حمل الوحدة',
  'Slab to beam to column to soil': 'من البلاطة للكمرة للعمود للتربة',
  'Size, type, clear spacing': 'المقاس والنوع والتباعد الصافي',
  // The tools section's source references: labels in the reader's language,
  // citations left as they are printed.
  'stiffness solution': 'حل بالمصفوفات',
  'unit-load theorem': 'نظرية حمل الوحدة',
  "the project's loads": 'أحمال المشروع',
  'the boreholes': 'الجسات',
  'One load moving over a span, and the line it draws.':
      'حمل الوحدة بيتحرك على العضو، والخط بيرسم تغير القيمة مع موضعه.',
  'Two tools: the analysis and the influence lines. Every other screen in the app keeps the way in it already had from the home page.': 'أداتان: التحليل الإنشائي وخطوط التأثير. وأي شاشة تانية في التطبيق ليها طريقها اللي كان من الرئيسية.',
  'COMPUTED': 'محسوب',
  'An input is missing, so nothing under it was computed':
      'فيه مدخل ناقص، فمفيش حاجة تحته اتحسبت',
  'Every number names the table it came from':
      'كل رقم مكتوب جنبه الجدول اللي جاي منه',
  'WIND': 'الرياح',
  'Design method': 'طريقة التصميم',
  'An ordinary building, 7-3': 'مبنى عادي، 7-3',
  'An unusual or vibrating structure': 'منشأ غير عادي أو معرض للاهتزاز',
  'Exposure': 'التعرض',
  'Building height': 'ارتفاع المبنى',
  'Plan dimension, long face': 'بعد المسقط، الوش الطويل',
  'Plan dimension, short face': 'بعد المسقط، الوش القصير',
  'Wind direction': 'اتجاه الرياح',
  'Roof shape': 'شكل السقف',
  'Roof slope': 'ميل السقف',
  'Which several-bay case': 'أنهي حالة من حالات البواكي المتعددة',
  'Where most of the openings are': 'مكان معظم الفتحات',
  'C_s, the structure coefficient': 'C_s، معامل المنشأ',
  'The height the internal k is read at': 'الارتفاع اللي يتقرأ عنده k الداخلي',
  'Structure material, for C_s': 'مادة المنشأ، ل C_s',
  'Separated storeys': 'أدوار منفصلة',
  'A lattice tower': 'برج شبكي',
  'Which case': 'أنهي حالة',
  'None, the ordinary building only': 'لا حاجة، المبنى العادي بس',
  'A fence or a billboard': 'سور أو لوحة إعلانات',
  'A chimney or a minaret': 'مدخنة أو مأذنة',
  'A vaulted roof': 'سقف قبوي',
  'A dome': 'قبة',
  'A canopy': 'مظلة',
  'A lattice frame': 'إطار شبكي',
  'Fence length, d': 'طول السور، d',
  'Fence height, h': 'ارتفاع السور، h',
  'Standing on the ground or lifted': 'قايم على الأرض ولا مرفوع',
  'Standing on the ground': 'قايم على الأرض',
  'Lifted on columns': 'مرفوع على أعمدة',
  'The section': 'المقطع',
  'Diameter, d': 'القطر، d',
  'Height, h': 'الارتفاع، h',
  'Depth of the projections, d-prime': 'عمق البروزات، d′',
  'Working, closed, or a minaret': 'شغالة، مقفولة، ولا مأذنة',
  'Angle round the perimeter, phi': 'الزاوية حول المحيط، phi',
  'Rise': 'الارتفاع',
  'Above a building, or on the ground': 'فوق مبنى ولا على الأرض',
  'Above a building': 'فوق مبنى',
  'Which part of the dome': 'أنهي جزء من القبة',
  'The upper half and the lower side quarters':
      'النص العلوي والأرباع الجانبية السفلية',
  'The lower front': 'الوش السفلي الأمامي',
  'The lower back': 'الوش السفلي الخلفي',
  'Slope of the surface': 'ميل السطح',
  'Depth, d': 'العمق، d',
  'The shape': 'الشكل',
  'Solidity ratio, e': 'نسبة الامتلاء، e',
  'Area of the members': 'مساحة الأعضاء',
  'Area the tower encloses': 'المساحة اللي البرج بيحيطها',
  'Flat members': 'أعضاء مسطحة',
  'Circular members': 'أعضاء دائرية',
  'no alpha, no beta': 'مفيش ألفا ولا بيتا',
  'Table': 'جدول',
  'Centre to centre': 'من المحور للمحور',
  'not set': 'مش مكتوب',
  'alpha': 'ألفا',
  'beta': 'بيتا',
  'M short': 'M القصير',
  'M long': 'M الطويل',
  'THE RIB': 'العصب',
  'Steel in the rib': 'حديد العصب',
  'the minimum governs, not the moment': 'الحد الأدنى هو الحاكم، مش العزم',
  'the moment governs': 'العزم هو الحاكم',
  'none': 'مفيش',
  'Moment on one rib': 'العزم على عصب واحد',
  'the moment per metre over the rib spacing':
      'العزم لكل متر على مسافة الأعصاب',
  'THE TOPPING': 'الطبقة العلوية',
  'Steel in the topping': 'حديد الطبقة العلوية',
  'the minimum governs': 'الحد الأدنى هو الحاكم',
  'Distribution mesh': 'شبكة التوزيع',
  '3 phi 6 per metre, the clause floor':
      '3 φ 6 لكل متر، الحد الأدنى اللي في البند',
  'TRANSVERSE RIBS': 'الأعصاب العرضية',
  'Count': 'العدد',
  'at mid-span': 'في منتصف البحر',
  'Bottom steel': 'الحديد السفلي',
  'never less than the main rib': 'مش أقل من العصب الرئيسي',
  'Top steel': 'الحديد العلوي',
  'half the bottom, not less': 'نص السفلي، ومش أقل',
  'LIMITS NOT MET': 'الحدود مش مستوفاة',
  'No fire period is set, so the fire cover is not checked against جدول 2-28':
      'مفيش مدة حريق متسجلة، فالغطاء مش بيتفحص على جدول 2-28',
  // The ribbed screen's own limits: the figures the app chose, beside the
  // ones that are his to change. The second reads parallel to
  // 'YOURS TO SET' above, which is the same promise on another card.
  'LIMITS THE APP SETS': 'حدود التطبيق',
  'YOURS TO CHANGE': 'عليك تغييرها',
  'THE PANEL': 'البلاطة',
  'THE FLOOR': 'نوع البلاطة',
  'Solid': 'مصمتة',
  'Which floor this building has. The loads are weighed by it: a solid slab weighs its thickness, and a hollow-block floor weighs the topping, the ribs and the blocks between them, which is lighter for the same depth. Every beam, column and footing reads that weight.': 'البلاطة اللي في المبنى ده نوعها إيه. الأحمال بتتوزن بيها: البلاطة المصمتة وزنها سمكها، والبلاطة الهوردي وزنها الشطفة والعصبيات والبلوك اللي بينهم، وده أخف لنفس السمك. وكل كمرة وعمود وقاعدة بيقرا الوزن ده.',
  'SUPPORT': 'الارتكاز',
  'COMPRESSION FLANGE': 'شفة الضغط',
  'TAP THE PLOT TO PLACE A COLUMN': 'دوس على الأرض عشان تحط عمود',
  'ADD A COLUMN BY HAND': 'ضيف عمود بإيدك',
  'Not placed: {0}.': 'مش متحط: ⁨{0}⁩.',
  '{0} taken off, {1} added by hand.': '⁨{0}⁩ اتشال، و⁨{1}⁩ اتضاف بإيدك.',
  'COMBINED FOOTING PAIRS': 'أزواج القواعد المشتركة',
  '{0} + {1} · {2} m apart': '⁨{0}⁩ + ⁨{1}⁩ · بينهم ⁨{2}⁩ م',
  'Send these pairs to the footings module': 'ابعت الأزواج دي لموديول القواعد',
  'Corners, x,y; x,y; ... in metres, in order round the plot':
      'الأركان، x,y; x,y; ... بالمتر، بالترتيب حوالين الأرض',
  'on the plan': 'على المسقط',
  '{0} · {1}': '⁨{0}⁩ · ⁨{1}⁩',
  'Take this column off': 'شيل العمود ده',
  'Its area goes to the columns around it.':
      'مساحته بتروح للأعمدة اللي حواليه.',
  'Take this grid into the model as its own columns':
      'خد الشبكة دي للموديل كأعمدة لوحدها',
  'No grid yet: the inputs above are not complete.':
      'مفيش شبكة لسه: المدخلات اللي فوق مش كاملة.',
  'base': 'القاعدة',
  'THICKNESS: THREE CONDITIONS': 'السمك: تلات شروط',
  'governing panel': 'البلاطة الحاكمة',
  'cl 4-3-1-3 · table (4-10), L/t at fy = 420':
      'بند 4-3-1-3 · جدول (4-10)، L/t عند fy = 420',
  'not applicable': 'مش منطبق',
  'a panel is outside the table: the deflection is calculated':
      'بلاطة بره الجدول: الترخيم محسوب',
  'within cl 4-3-1-3 (L/t): this thickness carries it':
      'جوه البند 4-3-1-3 (L/t): السمك ده شايلها',
  'cl 6-2-1-3-2 · a/divisor': 'بند 6-2-1-3-2 · a/المقسوم عليه',
  'cl 4-3-1-3-2 · Eq 4-82': 'بند 4-3-1-3-2 · معادلة 4-82',
  'at or over 6 m the equation is out of its licence':
      'عند 6 م أو أكتر المعادلة بره نطاق ترخيصها',
  'spans under 6 m': 'بحور أقل من 6 م',
  'ORIENTATIONS TRIED': 'الاتجاهات اللي اتجربت',
  'THE FOOTING': 'القاعدة',
  'the design follows these': 'التصميم ماشي على دي',
  'COLUMNS AND LOAD': 'الأعمدة والحمل',
  'P1 kN': 'P1 ك.ن',
  'P2 kN': 'P2 ك.ن',
  'spacing mm': 'المسافة مم',
  'c1 b mm': 'c1 b مم',
  'c1 h mm': 'c1 h مم',
  'c2 b mm': 'c2 b مم',
  'c2 h mm': 'c2 h مم',
  'SOIL AND MATERIALS': 'التربة والمواد',
  'q allowable kN/m²': 'q المسموح ك.ن/م²',
  'Haunch mm': 'الهامة مم',
  'fcu N/mm²': 'fcu نيوتن/مم²',
  'fy N/mm²': 'fy نيوتن/مم²',
  'FOOTING': 'القاعدة',
  'width mm': 'العرض مم',
  'thickness mm': 'السمك مم',
  'cover mm': 'الغطاء مم',
  'bottom bar mm': 'السيخ السفلي مم',
  'top bar mm': 'السيخ العلوي مم',
  'STRAP BEAM': 'كمرة الربط',
  'depth mm': 'العمق مم',
  'no project open: the wall was not written':
      'مفيش مشروع مفتوح: الحيطة مش متسجلة',
  'written as {0}, {1} m long': 'اتسجلت ⁨{0}⁩، طولها ⁨{1}⁩ م',
  'written as {0} walls, the outline as drawn':
      'اتسجلوا ⁨{0}⁩ حوائط، والحد الخارجي زي ما اترسم',
  'no project open: the member was not written':
      'مفيش مشروع مفتوح: العضو مش متسجل',
  'members drawn: {0}, every end on a column':
      'الأعضاء المرسومة: ⁨{0}⁩، وكل نهاية على عمود',
  'no project open: the column was not written':
      'مفيش مشروع مفتوح: العمود مش متسجل',
  'placed as {0} at ({1}, {2})': 'اتحط ⁨{0}⁩ عند (⁨{1}⁩, ⁨{2}⁩)',
  '{0} removed': '⁨{0}⁩ اتشال',
  'closed outline: {0} sides, {1} m2':
      'الحد الخارجي مقفول: ⁨{0}⁩ ضلع، ⁨{1}⁩ م²',
  'write the outline': 'سجل الحد الخارجي',
  'the point is at ({0}, {1}) m: place a column here?':
      'النقطة عند (⁨{0}⁩, ⁨{1}⁩) م: أحط عمود هنا؟',
  'column': 'عمود',
  'the line is {0} m: what is it?': 'الخط طوله ⁨{0}⁩ م: ده إيه؟',
  'beam': 'كمرة',
  'undo': 'تراجع',
  'finish outline': 'اقفل الحد الخارجي',
  'remove {0}': 'شيل ⁨{0}⁩',
  'redo': 'كرر',
  '{0} walls in this project, drawn above':
      '⁨{0}⁩ حيطة في المشروع ده، مرسومين فوق',
  'columns from the grid: {0}': 'أعمدة من الشبكة: ⁨{0}⁩',
  'columns: {0} from the grid, {1} placed on the plan':
      'الأعمدة: ⁨{0}⁩ من الشبكة، و⁨{1}⁩ متحطين على المسقط',
  'Design guide: every step, with its clause and page':
      'دليل التصميم: كل خطوة بندها وصفحتها',
  'Design guides': 'أدلة التصميم',
  '{0} steps': '{0} خطوة',
  'Footing guide': 'دليل القاعدة',
  'Re-design every footing on the chain\'s load':
      'أعد تصميم كل قاعدة على حمل السلسلة',
  'The soil': 'التربة',
  'FROM THE REPORT': 'من التقرير',
  'Allowable bearing kN/m2': 'قدرة التحمل المسموحة ك.ن/م2',
  'q all': 'q المسموح',
  'not entered: no footing is designed': 'مش مكتوب: مفيش قاعدة متصممة',
  'The cover rule': 'قاعدة الغطاء',
  'YOURS TO SET': 'عليك انت',
  'The haunch': 'الهامة',
  'Table 4-11, p 4-68': 'جدول 4-11، ص 4-68',
  'suggested {0} mm': 'مقترح ⁨{0}⁩ مم',
  'Pu kN': 'Pu ك.ن',
  'Mx kNm': 'Mx ك.ن.م',
  'My kNm': 'My ك.ن.م',
  'column b mm': 'العمود b مم',
  'column h mm': 'العمود h مم',
  'Re-designed on the chain\'s load': 'اتصممت من جديد على حمل السلسلة',
  'Mx and My are the frame\'s joint moments at the column base, from the column design. Type over one and it becomes yours.': 'Mx وMy هما عزوم الوصلة بتاعة الإطار عند قاعدة العمود، جاية من تصميم الأعمدة. لو كتبت فوق أي واحد فيهم يبقى رقمك إنت.',
  'Pile cap guide': 'دليل القاعدة على الخوازيق',
  'THE FOUNDATION': 'الأساس',
  'The footings in this project stand on these piles':
      'قواعد المشروع ده قايمة على الخوازيق دي',
  'THE CAP': 'القاعدة',
  'length B mm': 'الطول B مم',
  'width L mm': 'العرض L مم',
  'thickness t mm': 'السمك t مم',
  'CONCRETE AND STEEL': 'الخرسانة والحديد',
  'centre x mm': 'المركز x مم',
  'centre y mm': 'المركز y مم',
  'LOAD': 'الحمل',
  'Ps kN': 'Ps ك.ن',
  'Msx kNm': 'Msx ك.ن.م',
  'Msy kNm': 'Msy ك.ن.م',
  'PILES': 'الخوازيق',
  'pile φ mm': 'قطر الخازوق φ مم',
  'capacity kN': 'القدرة ك.ن',
  'count': 'العدد',
  'COLUMN POSITION': 'موضع العمود',
  'building code': 'كود البناء',
  'code': 'الكود',
  'practice': 'العرف',
  '{0} risers, span {1} mm, t {2} mm (needs {3})':
      '⁨{0}⁩ قايمة، البحر ⁨{1}⁩ مم، t ⁨{2}⁩ مم (محتاج ⁨{3}⁩)',
  'As {0} mm2/m, spacing {1} mm, reaction {2} kN/m':
      'As ⁨{0}⁩ مم2/م، المسافة ⁨{1}⁩ مم، رد الفعل ⁨{2}⁩ ك.ن/م',
  'How the flight is held': 'القلبة متثبتة إزاي',
  'Stair type': 'نوع السلم',
  'Waist': 'صدر السلم',
  'Saw-tooth': 'مسنن',
  'What does the landing sit on?': 'البسطة قايمة على إيه؟',
  'Wall': 'حيطة',
  'Slab alone': 'بلاطة لوحدها',
  'The bay you marked in the plan': 'الباكية اللي علمتها على المسقط',
  'USE IT': 'استخدمه',
  'THE SLAB': 'البلاطة',
  'no design load: a load is missing on the Loads screen':
      'مفيش حمل تصميم: فيه حمل ناقص في شاشة الأحمال',
  'No sheet: the project has not set {0}.': 'مفيش جدول: المشروع مش كاتب ⁨{0}⁩.',
  'the app\'s demo values: no project is open':
      'قيم التطبيق التجريبية: مفيش مشروع مفتوح',
  'the project\'s slab inputs': 'مدخلات البلاطة في المشروع',
  'cover': 'الغطاء',
  'bar': 'السيخ',
  'not designed: the project has not set {0}':
      'مش متصممة: المشروع مش كاتب ⁨{0}⁩',
  'not designed: the Loads screen has no {0}':
      'مش متصممة: شاشة الأحمال مفهاش ⁨{0}⁩',
  'yes, all five conditions pass': 'أيوه، الخمس شروط كلها مستوفاة',
  'no, see the five below': 'لأ، بص على الخمسة اللي تحت',
  'V to q to the pressure': 'من سرعة الرياح إلى ضغطها',
  'Boreholes, piles': 'الجسات والخوازيق',
  'Building': 'المبنى',
  'Elevation, floors, loads': 'المناسيب والأدوار والأحمال',
  'Two columns, one base': 'عمودين وقاعدة واحدة',
  'Hollow block': 'بلوك مفرغ',
  'Panelled': 'الكمرات المتقاطعة',
  'Panelled guide': 'دليل الكمرات المتقاطعة',
  'Hollow block guide': 'دليل البلوك المفرغ',
  'Waffle guide': 'دليل الوافل',
  'Wall guide': 'دليل الحوائط',
  'Stair guide': 'دليل السلالم',
  'AutoCAD': 'أوتوكاد',
  'Crossing beams, both ways': 'كمرات متقاطعة في الاتجاهين',
  'Calculation tools': 'أدوات الحساب',
  'Every screen that works a number out, in the catalogue\'s order.':
      'كل شاشة بتطلع رقم، بترتيب الكتالوج.',
  'Ribbed slab, 6-2-2': 'بلاطة أعصاب، 6-2-2',
  'Panelled beams': 'كمرات متقاطعة',
  'Grid, 6-2-4': 'شبكة، 6-2-4',
  'THE SHARES': 'الأنصبة',
  'PERIMETER BEAMS B3/B4': 'كمرات المحيط B3/B4',
  'HANGERS': 'المعلقات',
  'THE COEFFICIENTS': 'المعاملات',
  'THE BEAM': 'الكمرة',
  'THE PERIMETER BEAM': 'كمرة المحيط',
  'Span ratio g': 'نسبة البحر g',
  'alpha, short direction': 'ألفا، الاتجاه القصير',
  'beta, long direction': 'بيتا، الاتجاه الطويل',
  'B1, short direction': 'B1، الاتجاه القصير',
  'B2, long direction': 'B2، الاتجاه الطويل',
  'Line load': 'حمل الكمرة',
  'Moment wL²/8': 'العزم wL²/8',
  'after the sin theta reduction': 'بعد معامل sinθ',
  'Flange b': 'عرض الشفة b',
  'Effective depth d': 'العمق الفعال d',
  'Steel As': 'الحديد As',
  'At a crossing, from B1': 'عند التقاطع، من B1',
  'M at the edge, wL²/11': 'العزم عند الطرف wL²/11',
  'M inside, wL²/9': 'العزم في الداخل wL²/9',
  'B3, spanning the short way': 'B3، في الاتجاه القصير',
  'B4, spanning the long way': 'B4، في الاتجاه الطويل',
  'Short span m': 'البحر القصير م',
  'Long span m': 'البحر الطويل م',
  'B1 spacing m': 'تباعد B1 م',
  'B2 spacing m': 'تباعد B2 م',
  'Width mm': 'العرض مم',
  'Depth mm': 'العمق مم',
  'Slab mm': 'البلاطة مم',
  'Cover mm': 'الغطاء مم',
  'Area factor m': 'معامل المساحة م',
  'B4 area factor m': 'معامل مساحة B4 م',
  'B4 extra kN/m': 'زيادة على B4 kN/m',
  'B3 span m': 'بحر B3 م',
  'B4 span m': 'بحر B4 م',
  'Shaker table': 'جدول شاكر',
  'Grashoff': 'جراشوف',
  'designed for': 'مصمم على',
  'Not designed: a field is empty.': 'مش مصمم: فيه خانة فاضية.',
  'The crossing beam has no steel yet.': 'كمرة التقاطع لسه من غير حديد.',
  'share × spacing × W_av': 'النسبة × التباعد × W_av',
  'multiplies W_av for the beams spanning the short way':
      'بيضرب W_av لكمرات الاتجاه القصير',
  'multiplies W_av for the beams spanning the long way':
      'بيضرب W_av لكمرات الاتجاه الطويل',
  'the least of 16 ts + b, the spacing, and b + L/5':
      'الأقل من 16 ts + b والتباعد و b + L/5',
  'to the level of As, so the centre of the layers':
      'لمستوى As، يعني مركز الطبقات',
  'the table: alpha and beta multiply W_av, they do not add to one':
      'الجدول: ألفا وبيتا بيضربوا W_av ومجموعهم مش 1',
  'Grashoff, the option: alpha + beta = 1': 'جراشوف (خيار): ألفا + بيتا = 1',
  'outside the 1.0 to 1.5 the clause asks for':
      'بره 1.0 ل1.5 اللي البند بيطلبها',
  'ECP 203/2025': 'ECP 203/2025',
  'per footing, {0} × {1} × {2} m, punching {3}':
      'لكل قاعدة، ⁨{0}⁩ × ⁨{1}⁩ × ⁨{2}⁩ م، الثقب ⁨{3}⁩',
  'per footing': 'لكل قاعدة',
  'per cap': 'لكل قاعدة خوازيق',
  'per wall': 'لكل حيطة',
  '{0} identical, {1}': '⁨{0}⁩ متطابقة، ⁨{1}⁩',
  'per panel, {0} × {1} m': 'لكل بلاطة، ⁨{0}⁩ × ⁨{1}⁩ م',
  'per wall, {0} mm thick, {1} m long, {2} m high':
      'لكل حيطة، سمك ⁨{0}⁩ مم، طول ⁨{1}⁩ م، ارتفاع ⁨{2}⁩ م',
  'per stair, {0} m floor to floor': 'لكل سلم، ⁨{0}⁩ م من دور لدور',
  'footings with no column in the model, so they are not drawn':
      'قواعد ملهاش عمود في الموديل، فمش مرسومة',
  'two footings claim column': 'قاعدتين على نفس العمود',
  'Roof off': 'السقف مقفول',
  'Roof on': 'السقف مفتوح',
  'Wall open': 'الحيطة مفتوحة',
  'Wall closed': 'الحيطة مقفولة',
  'nothing selected - tap any part to see it':
      'مفيش حاجة مختارة، دوس على أي جزء تشوفه',
  'kN': 'kN',
  'kN/m': 'ك.ن/م',
  'thickness x density, from the model': 'السمك × الكثافة، من الموديل',
  'the four Loads inputs, added': 'مدخلات الأحمال الأربعة، مجموعها',
  'weight x height, from the Loads screen': 'الوزن × الارتفاع، من شاشة الأحمال',
  'the code\'s factor': 'معامل الكود',
  'wu kN/m': 'wu ك.ن/م',
  'PILE IN UPLIFT': 'خازوق تحت رفع',
  'Every pile is in compression; the least loaded is {0} kN.':
      'كل الخوازيق تحت ضغط؛ وأقلها تحميلا ⁨{0}⁩ ك.ن.',
  'b_o {0} mm, {1} piles deducted; demand against capacity.':
      'b_o ⁨{0}⁩ مم، بعد خصم ⁨{1}⁩ خازوق؛ الطلب مقابل القدرة.',
  'b_o π(φ + d) = {0} mm; demand against capacity.':
      'b_o π(φ + d) = ⁨{0}⁩ مم؛ الطلب مقابل القدرة.',
  'As {0} mm², against Mu,max of Table 4-1.':
      'As ⁨{0}⁩ مم²، مقابل Mu,max من جدول 4-1.',
  'As {0} mm² in the other direction.': 'As ⁨{0}⁩ مم² في الاتجاه التاني.',
  'BEARING': 'التحمل',
  't': 't',
  'L': 'L',
  'H': 'H',
  'Pu': 'Pu',
  'M2': 'M2',
  'M1': 'M1',
  'k': 'k',
  'Fixed': 'مثبت',
  'Pin': 'مفصل',
  'Roller': 'رولر',
  'Free': 'حر',
  'Pinned': 'مفصلي',
  'Continuous': 'مستمر',
  'Bay widening under the thrust': 'اتساع الباكية تحت الدفع',
  'Q_ujh': 'Q_ujh',
  'Q_ujmax': 'Q_ujmax',
  'Column guide': 'دليل العمود',
  'one column': 'عمود واحد',
  '{0} columns': '⁨{0}⁩ عمود',
  'DXF shop drawing for this group': 'رسمة تنفيذية DXF للمجموعة دي',
  'How this was computed': 'اتحسب إزاي',
  'NOT DONE': 'مش منفّذ',
  'THE APP NOW': 'التطبيق دلوقتي',
  '{0} STEPS': '⁨{0}⁩ خطوة',
  'LESS': 'أقل',
  'THE REST': 'الباقي',
  'the row checks': 'فحوص السطر',
  'the curve reads': 'المنحنى بيقول',
  'the axial alone': 'المحوري لوحده',
  'the moment': 'العزم',
  'kN/m²': 'ك.ن/م²',
  'Wall weight': 'وزن الحيطة',
  'Clear height of the wall': 'الارتفاع الصافي للحيطة',
  'The drawing is saved, but the share sheet did not open':
      'الرسمة اتحفظت، بس شيت المشاركة مفتحش',
  'The drawing could not be made': 'الرسمة مقدرتش تتعمل',
  'DXF shop drawing for this page': 'رسمة تنفيذية DXF للصفحة دي',
  'Combined footings': 'قواعد مشتركة',
  'a load': 'حمل',
  'Beam guide': 'دليل الكمرة',
  'ECP 203/2025 · every step, its clause and its page':
      'ECP 203/2025 · كل خطوة بندها وصفحتها',
  '{0} mm': '⁨{0}⁩ مم',
  'the beam\'s own width, read from the frame':
      'عرض الكمرة نفسه، مقروء من الإطار',
  'panel {0} is not designed: the Loads screen has no {1}':
      'البلاطة ⁨{0}⁩ مش متصممة: شاشة الأحمال مفهاش ⁨{1}⁩',
  'no fire period set': 'زمن مقاومة الحريق مش مكتوب',
  'from the project': 'من المشروع',
  'Not computed: the project has not set {0}.':
      'مش محسوب: المشروع مش كاتب ⁨{0}⁩.',
  'Not computed: the project has not set:': 'مش محسوب: المشروع مش كاتب:',
  'The project holds nothing of this kind yet.':
      'المشروع لسه مفيهوش حاجة من النوع ده.',
  'These are his building\'s own numbers, filled in below: the bays he measured, the floors and the storey height. They are a starting point, not a claim about your building. Change any of them. The design load is not typed here: it is the Loads screen\'s own result, so a new project has none until its loads are entered.': 'دي أرقام مبناه هو، مكتوبة تحت: البواكي اللي قاسها، والأدوار، وارتفاع الدور. دي نقطة بداية، مش كلام عن مبناك انت. غير أي رقم منها. حمل التصميم مش مكتوب هنا: هو ناتج شاشة الأحمال نفسها، فالمشروع الجديد ملهوش حمل لحد ما تتكتب أحماله.',
  'the list could not be read: {0}': 'القايمة مقدرتش تتقرأ: ⁨{0}⁩',
  'Open a project': 'افتح مشروع',
  'The file could not be written.': 'الملف مقدرش يتكتب.',
  'Assumed for the weight: the net allowable pressure is computed on this, not on the designed thickness': 'مفترض لحساب الوزن: الضغط الصافي المسموح بيتحسب على السماكة دي، مش على السماكة المصممة',
  'The sheet\'s assumptions': 'افتراضات الشيت',
  'FROM HIS WORKBOOK': 'من شيت المكتب',
  'Working space': 'مسافة العمل',
  'drives the excavation and the backfill': 'بيحدد الحفر والردم',
  'Blinding thickness': 'سمك النظافة',
  'mm': 'مم',
  'drives the plain concrete quantity': 'بيحدد كمية الخرسانة العادية',
  'Assumed thickness for soil pressure': 'السماكة المفترضة لضغط التربة',
  'Cover and bar diameter': 'الغطاء وقطر السيخ',
  'a LAP splice at each casting joint, two laps a bar: 1.3 L_d from 4-2-5-4-1 item c on printed 4-58, computed at this group\'s own φ{0}. L_d at φ{0}, fcu 30 and fy 400 is {1} mm, so the splice is {2} mm and the two laps are {3} mm of bar. The sheet carries one 1040 mm for every diameter, which is this same rule at φ16 only': 'وصلة تراكب عند كل فاصل صب، تراكبين للسيخ: 1.3 L_d من ⁦4-2-5-4-1⁩ بند ج ص ⁦4-58⁩، محسوبة على φ{0} بتاع المجموعة دي. L_d عند φ{0} وfcu 30 وfy 400 = {1} مم، فالوصلة {2} مم والتراكبين {3} مم سيخ. الشيت بيحمل 1040 مم لكل قطر، وهي نفس القاعدة عند φ16 بس',
  'Not entered: {0}.\nNo pile cap is designed: the capacity is q_cup ~ sqrt(fcu / gamma_c) and the steel is As ~ 1/fy, so both grades are part of the design. Enter them on the slab screen with f_y, and the checks fill in.': 'مش مدخلة: {0}.\nمفيش كاب متصمم: المقاومة q_cup ~ sqrt(fcu / gamma_c) والحديد As ~ 1/fy، فالرتبتين جزء من التصميم. دخلهم في شاشة البلاطة مع fy، والفحوصات تتملي.',

  // The plan drawing sheet
  'Plan': 'المسقط',
  'Back': 'رجوع',
  'Undo': 'تراجع',
  'Redo': 'إعادة',
  'SELECT': 'تحديد',
  'WALL': 'حيطة',
  'BEAM': 'كمرة',
  'Copy': 'نسخ',
  'Move 0.25 m down': 'تحريك 0.25 م لتحت',
  'Move 0.25 m up': 'تحريك 0.25 م لفوق',
  'Move 0.25 m left': 'تحريك 0.25 م للشمال',
  'Move 0.25 m right': 'تحريك 0.25 م لليمين',
  'Rotate 90°': 'لف 90°',
  'Tap a wall, a beam, a column or a hole to pick it.':
      'المس حيطة أو كمرة أو عمود أو فتحة تختارها.',
  'Two taps draw a beam: a member the grid cannot place.':
      'ضغطتين بيرسموا كمرة: عضو الشبكة مش قادرة تحطه.',
  'Two taps draw a hole in the floor.': 'ضغطتين بيرسموا فتحة في البلاطة.',
  'Tap for what this screen does not do yet.':
      'اضغط تشوف اللي الشاشة دي لسه مش بتعمله.',
  'that layer is locked': 'الطبقة دي مقفولة',
  'a column or a hole stays on its own layer':
      'العمود والفتحة بيفضلوا على طبقتهم',
  'a hole that size is a slip of the finger': 'فتحة بالمقاس ده غلطة صباع',
  'moved to {0}': 'اتنقلت على {0}',
  'ALL DIMENSIONS IN mm · every wall, beam and hole is written to the project as it is drawn. ': 'كل الأبعاد بالمليمتر · كل حيطة وكمرة وفتحة بتتكتب في المشروع وهي بتترسم. ',
  'NOT IN THIS BUILD: slabs · stairs · chained and angular dimensions · properties · DXF and PDF out of this drawing': 'مش في البيلد ده: بلاطات · سلالم · أبعاد متسلسلة وزوايا · خصائص · DXF و PDF من الرسمة دي',
  'W': 'ح',
  'B': 'ك',
  'C': 'ع',
  'O': 'ف',
  'V': 'ف',
  'BEAM above slab': 'كمرة فوق البلاطة',
  'OPENING': 'فتحة',
  'ERASE': 'مسح',
  'GRID': 'شبكة',
  'END': 'طرف',
  'MID': 'منتصف',
  'PERP': 'عمودي',
  'ORTHO': 'قائم',
  '6-2-1-3 item 4': '6-2-1-3 بند 4',
  '6-2-1-3 item 7': '6-2-1-3 بند 7',
  '6-2-1-3 item 5, placed at the top face': '6-2-1-3 بند 5، عند الوش العلوي',
  '6-2-1-1-1 to 6-2-1-3': '6-2-1-1-1 إلى 6-2-1-3',
  '6-2-1-1-1 to 6-2-1-3, on the cantilever moment':
      '6-2-1-1-1 إلى 6-2-1-3، على عزم الكابولي',
  'one-way slab design on the landing span, 6-2-1-1-1 to 6-2-1-3':
      'تصميم بلاطة اتجاه واحد على بحر البسطة، 6-2-1-1-1 إلى 6-2-1-3',
  'Eq 4-66 (4-50); the bend factor 0.75 is table 4-7':
      'معادلة 4-66 (4-50)؛ معامل الانحناء 0.75 من جدول 4-7',
  'a fifth of the main steel and four bars a metre, 6-2-1-3 item 7':
      'خُمس الحديد الأساسي وأربع أسياخ في المتر، 6-2-1-3 بند 7',
  'minimum steel, 6-2-1-3 item 6: the section needs it even where the moment does not':
      'الحد الأدنى للحديد، 6-2-1-3 بند 6: القطاع محتاجه حتى لو العزم مش محتاجه',
  'practice — no clause: a bar at the nosing to hold the arris':
      'عارف — مفيش بند: سيخ عند النائمة يمسك الحرف',
  'engineering judgement: the landing edge is a support, so the moment there is negative':
      'تقدير هندسي: طرف البسطة ركيزة، فالعزم هناك سالب',
  'reference p.27, S2 Cantilever: practice, not a code clause':
      'مرجع ص.27، S2 كابولي: عارف، مش بند كود',
  'the beam engine: designBeam, ECP 203 ch.4':
      'محرك الكمرات: designBeam، الكود المصري 203 باب 4',
  'the geometry of a saw-tooth soffit': 'هندسة سقف مسنن',
  '2 phi 10 per step, reference p.187 (practice)':
      'سيخان 10 لكل درجة، مرجع ص.187 (عارف)',
  '5 phi 8 per metre, reference p.184 (practice); the greater of it and 0.0015 b t, 6-2-1-2-3': '5 أسياخ 8 في المتر، مرجع ص.184 (عارف)؛ الأكبر منه ومن 0.0015 b t، 6-2-1-2-3',
  '0.0015 b t, 6-2-1-2-3; 5 phi 8/m is the reference\'s practice':
      '0.0015 b t، 6-2-1-2-3؛ و5 أسياخ 8/م هي عارف المرجع',
  'no drop is entered: the first flight starts at floor level. If it starts below, enter the depth and this row checks the vertical anchorage into it.': 'مفيش هبوط مدخل: أول قلبة بتبدأ عند منسوب الأرضية. لو بتبدأ تحته، ادخل العمق والسطر ده يفحص التماسك الرأسي جواه.',
  'As/3 at the top face: engineering judgement for partial restraint, not a clause; L/4 each side, practice': 'As/3 عند الوش العلوي: تقدير هندسي لتقييد جزئي، مش بند؛ L/4 على كل جانب، عارف',
  'As/3 at the top over the flight edge: engineering judgement for partial restraint, not a clause':
      'As/3 عند الوش العلوي على طرف القلبة: تقدير هندسي لتقييد جزئي، مش بند',
  'flight by flight: {0}': 'قلبة ورا قلبة: {0}',
  'Riser': 'القائمة',
  'Going': 'النائمة',
  'Risers': 'القوائم',
  'Slope': 'الميل',
  'Half landing': 'بسطة نصف الدور',
  'Clear height over the flight': 'الارتفاع الصافي فوق القلبة',
  'Stair width': 'عرض السلم',
  'Clear height': 'الارتفاع الصافي',
  'FROM THE SPACE': 'من الفراغ',
  'WHAT IT IS': 'إيه هو',
  'WITH SOURCES': 'بمصادره',
  'THE LIMITS IT WAS JUDGED BY': 'الحدود الحاكمة',
  'ONE-WAY SLAB': 'بلاطة اتجاه واحد',
  'ONE COMPUTED STAIR': 'سلم واحد محسوب',
  'IN BAND': 'داخل المدى',
  'from the storey height, under the code maximum':
      'من ارتفاع الدور، تحت الحد الأقصى في الكود',
  'from the riser through 2R + T': 'من القائمة على 2R + T',
  'practice, band 600 to 640': 'العارف، بين 600 و640',
  'from the riser and the going': 'من القائمة والنائمة',
  'four goings, art. 100': 'أربع نائمات، بند 100',
  'the storey less what hangs over it': 'الدور ناقص اللي بيتدلدل عليه',
  'Riser, maximum': 'القائمة، الأقصى',
  'Going, minimum': 'النائمة، الأدنى',
  'Going, maximum': 'النائمة، الأقصى',
  'Risers in a row': 'قوائم متتالية',
  'Landing, in goings': 'البسطة، بالنائمات',
  'Width, up to four units': 'العرض، لحد أربع وحدات',
  'Width, over four units': 'العرض، فوق أربع وحدات',
  'Comfort 2R + T, low': 'الراحة 2R + T، الأدنى',
  'Comfort 2R + T, high': 'الراحة 2R + T، الأعلى',
  'Egyptian Building Code 119/2008, art. 100': 'الكود المصري 119/2008، بند 100',
  'Practice (2R + T), no code clause': 'العارف (2R + T)، مفيش بند',
  'Practice (2R + 1), no code clause': 'العارف (2R + 1)، مفيش بند',
  'Practice, upper bound on a going': 'العارف، حد أعلى للنائمة',
  'Design moment M cos theta': 'عزم التصميم M cos θ',
  'Load the heaviest flight puts on the beam':
      'الحمل اللي أثقل قلبة بتحطه على الكمرة',
  'Landing beam, designed': 'كمرة البسطة، متصممة',
  'Steel per step': 'حديد الدرجة',
  'Bars per step': 'أسياخ الدرجة',
  'Self weight, the reference way': 'الوزن الذاتي بطريقة المرجع',
  'The stair against the storey': 'السلم مقابل الدور',
  'half the factored load over the flight span, per metre of beam':
      'نص الحمل التصميمي على بحر القلبة، لكل متر كمرة',
  '24 kN/m3 on the inclined waist plus half a rise':
      '24 kN/m3 على السقف المائل زائد نص القائمة',
  'self weight plus the finishes': 'الوزن الذاتي زائد التشطيبات',
  'per step, not the S1 count across the width':
      'لكل درجة، مش عدد S1 على العرض',
  'accepted stair practice (ref. p.17); not a code clause':
      'عارف مقبول في السلالم (مرجع ص.17)؛ مش بند كود',
  't less the cover less half the bar': 'السُمك ناقص الغطاء ناقص نص السيخ',
  'rectangular stress block, fcd = fcu/1.5':
      'كتلة إجهاد مستطيلة، fcd = fcu/1.5',
  '6-2-1-3 item 1': '6-2-1-3 بند 1',
  'Cover, from the cover module': 'الغطاء، من موديول الغطاء',
  't_av = t + 70: an approximation for a 140 mm going, not used here (it under-reads at 175)':
      't_av = t + 70: تقريب لنائمة 140 مم، مش مستخدم هنا (بيقل عند 175)',
  'OWN DESIGN': 'تصميم داخلي',
  'one-way strip {0} m2': 'شريط اتجاه واحد {0} m2',
  '45 deg triangle {0} m2': 'مثلث 45° {0} m2',
  '45 deg trapezoid {0} m2': 'شبه منحرف 45° {0} m2',
  ' of {0} m2 net, {1} m2 opening': ' من {0} m2 صافي، {1} m2 فتحة',
  'The column\'s own weight': 'وزن العمود نفسه',
  'its section x its whole length, counted once':
      'مقطعه × طوله الكامل، محسوب مرة واحدة',
  'the beam ends arriving here, their shares added':
      'أطراف الكمرات اللي بتوصل هنا، بحصصها مجموعة',
  'ITS OWN VALUE': 'قيمتها هي',
  'MATCHES THE CHAIN': 'مطابقة للسلسلة',
  'NO LOAD AT ALL': 'مفيش حمل خالص',
  'NOT CHECKED': 'مش متفحص',
  'in equals out': 'الداخل يساوي الخارج',
  'every beam and column in the middle: what arrives also leaves, and each edge is counted once': 'كل كمرة وكل عمود في النص: اللي بيدخل بيخرج برضه، وكل وصلة بتتحسب مرة واحدة',
  'every element that takes a load hands it on, and each edge has a next one':
      'كل عنصر بياخد حمل بيسلّمه، وكل وصلة ليها اللي بعدها',
  'nothing carries it: the load reaches no soil from here':
      'مفيش حاجة بتكمّله: الحمل مش بيوصل تربة من هنا',
  'nothing arrives, nothing leaves': 'مفيش داخل ومفيش خارج',
  'nothing: this is where the load starts': 'ولا حاجة: هنا الحمل بيبدأ',
  'no cut': 'مفيش قطع',
  'no design load': 'مفيش حمل تصميمي',
  'the Loads screen has a box empty, so there is no design load':
      'في شاشة الأحمال خانة فاضية، فمفيش حمل تصميمي',
  'the soil takes the floors plus the columns\' own weight; the slabs are the floors alone, so the gap is the columns': 'التربة بتاخد الأدوار زايد وزن الأعمدة نفسها؛ والبلاطات هي الأدوار لوحدها، فالفرق هو الأعمدة',
  'every column, section x its own length x 25 kN/m3, counted once at the base':
      'كل عمود، مقطعه × طوله × 25 kN/m3، محسوب مرة واحدة عند القاعدة',
  'thickness {0}': 'سُمك {0}',
  'Columns\' own weight, {0} columns': 'وزن الأعمدة نفسها، {0} عمود',
  'every footing, {0} floors': 'كل قاعدة، {0} أدوار',
  'slabs over {0} floors + columns\' weight, less what the soil and the columns with no footing take': 'البلاطات على {0} دور + وزن الأعمدة، ناقص اللي التربة والأعمدة اللي من غير قاعدة بياخدوه',
  'the chain gives {0} kN; the footings screen shows no load for this column, so the two cannot be compared': 'السلسلة بتدي {0} kN؛ وشاشة القواعد مش بتعرض حمل للعمود ده، فالاتنين مش ينفع يتقارنوا',
  'the chain gives {0} kN; the footings screen\'s own figure differs by {1} kN':
      'السلسلة بتدي {0} kN؛ ورقم شاشة القواعد بيفرق بـ {1} kN',
  '{0} via {1}': '{0} عبر {1}',
  '{0} dead + {1} live': '{0} ميت + {1} حي',
  'not computed: {0}': 'مش محسوب: {0}',
  'Add a hole': 'ضيف فتحة',
  'STOPS HERE': 'بيوقف هنا',
  'NOT IN THE SOIL': 'مش في التربة',
  'NONE': 'مفيش',
  'MIDPOINT': 'منتصف',
  'PERPENDICULAR': 'عمودي',
  'ON WALL': 'على الحيطة',
  'FREE': 'حر',
  'DONE': 'تم',
  'Fit': 'ملء الشاشة',
  'Zoom in': 'تكبير',
  'Zoom out': 'تصغير',
  'DRAWING SHEET · METRES': 'لوحة الرسم · بالمتر',
  'Two taps draw a wall.': 'ضغطتين بيرسموا حيطة.',
  'One tap places a column.': 'ضغطة واحدة تحط عمود.',
  'Tap a wall or a column to pick it.': 'اضغط حيطة أو عمود لتحديده.',
  'Tap what should go.': 'اضغط اللي عايز تشيله.',
  'Next point, or DONE to end the wall.':
      'النقطة اللي بعدها، أو «تم» لإنهاء الحيطة.',
  'Tap once for the start of a wall and once for its end. A column is one tap. The grid, the wall ends and the right angle catch the point for you.': 'اضغط مرة لبداية الحيطة ومرة لنهايتها. والعمود ضغطة واحدة. والشبكة وأطراف الحيطان والزاوية القائمة بيمسكوا النقطة بدالك.',
  'DRAW THE PLAN': 'ارسم المسقط',

  // The plan editor's own words: the tools, the layers, the panel and the
  // refusals a sheet with no project open prints.
  'HOLE': 'فتحة',
  'SLABS': 'بلاطات',
  'OPENINGS': 'فتحات',
  'DIMENSIONS': 'أبعاد',
  'DRAWING SHEET': 'لوح الرسم',
  'FLOOR': 'الدور',
  'MEMBERS': 'العناصر',
  'LENGTH': 'الطول',
  'ENDPOINT': 'نقطة النهاية',
  'Make a project': 'اعمل مشروع',
  'Pick a member': 'اختر عنصر',
  'Nothing on the sheet yet': 'مفيش حاجة على الشيت لسه',
  'Try again': 'حاول تاني',
  'Reading the projects folder…': 'بيتقرا مجلد المشاريع…',
  'We could not read the projects folder.': 'مقدرناش نقرا مجلد المشاريع.',
  'closed outline': 'محيط مقفول',
  'Floor {0}': 'الدور {0}',
  'The storeys': 'الأدوار',
  'PER STOREY': 'لكل دور',
  'geometric share, {0} kN at the areal load':
      'توزيع هندسي، {0} kN عند الحمل التصميمي',
  'INCOMPLETE': 'ناقص',
  'BALANCED': 'متوازن',
  'NO FOOTING': 'مفيش قاعدة',
  '{0} routes, each counted once': '{0} مسارات، كل واحدة محسوبة مرة واحدة',
  'area x {0} kN/m2': 'المساحة × {0} kN/م²',
  'every storey that stands on it, plus the column itself':
      'كل دور بيقف عليه، زائد العمود نفسه',
  'AN INPUT': 'مدخل ناقص',
  'Area': 'المساحة',
  'Area of holes in the floors': 'مساحة الفتحات في البلاطات',
  'Area of slab it stands under': 'مساحة البلاطة اللي واقف عليها',
  'Areal design load': 'الحمل التصميمي للمتر',
  'Arrives here': 'بيوصل هنا',
  'Beams and columns': 'كمرات وأعمدة',
  'CARRIES FROM / HANDS TO': 'شايل من / بيسلّم لـ',
  'Carries from': 'شايل من',
  'Columns reaching no soil': 'أعمدة مش واصلة للتربة',
  'Columns with no footing': 'أعمدة من غير قاعدة',
  'Columns with no footing under them': 'أعمدة مفيهاش قاعدة تحتها',
  'Difference, in less out': 'الفرق: الداخل ناقص الخارج',
  'EDGES': 'الوصلات',
  'EVERY CUT': 'كل قطع',
  'EVERY EDGE': 'كل وصلة',
  'EVERY NUMBER SOURCED': 'كل رقم بمصدره',
  'Element': 'عنصر',
  'Elements that do not balance': 'عناصر مش متوازنة',
  'Finishes, partitions, plaster': 'تشطيبات، قواطيع، محارة',
  'Hands on': 'بيسلّم لـ',
  'Hands to': 'بيسلّم لـ',
  'Holes in the floors': 'فتحات في البلاطات',
  'Into the slabs, one floor': 'داخل البلاطات، دور واحد',
  'Into the soil, all floors': 'داخل التربة، كل الأدوار',
  'LEAK': 'تسريب',
  'Load at the base': 'الحمل عند القاعدة',
  'Load, one floor': 'الحمل، دور واحد',
  'NAMED': 'مسمّى',
  'One element, both ways': 'عنصر واحد، الاتجاهين',
  'Out of the columns, one floor': 'خارج من الأعمدة، دور واحد',
  'Panels': 'بلاطات',
  'ROUTES': 'المسارات',
  'SOURCES': 'المصادر',
  'STOPS': 'بيوقف',
  'Slab against soil': 'البلاطة مقابل التربة',
  'Slab area the chain carries': 'مساحة البلاطة اللي السلسلة شايلاها',
  'THE DIFFERENCE': 'الفرق',
  'The footings screen holds': 'شاشة القواعد شايلة',
  'The tree, level by level': 'الشجرة، مرحلة بمرحلة',
  'The whole chain': 'السلسلة كلها',
  'Through which beam': 'عن طريق أنهي كمرة',
  'Totals': 'الإجماليات',
  'Tree': 'الشجرة',
  'What a column carries': 'العمود شايل إيه',
  'Where a panel goes': 'البلاطة بتروح فين',
  'Where the load stops': 'الحمل بيوقف فين',
  'Which beams take it': 'أنهي كمرات بتاخده',
  'an input, not computed here': 'مدخل، مش محسوب هنا',
  'area x areal load': 'المساحة × الحمل التصميمي',
  'every panel, once': 'كل بلاطة مرة واحدة',
  'named below, not dropped': 'مسمّى تحت، مش مسقوط',
  'no footing in the footings screen': 'مفيش قاعدة في شاشة القواعد',
  'nothing carries it on: no footing under this column':
      'مفيش حاجة شايلاه: مفيش قاعدة تحت العمود ده',
  'split between the beams around it': 'مقسّمة على الكمرات اللي حواليها',
  'taken out of the panels, not carried': 'متشالة من البلاطات، مش متشالة بحمل',
  'the only line that leaves the last stage short':
      'السطر الوحيد اللي بيخلّي المرحلة الأخيرة ناقصة',
  'the sum of the edges, not a copy of the line above':
      'مجموع الوصلات، مش نسخة من السطر اللي فوقه',
  'you drew it: the Beams screen designs it':
      'إنت رسمتها: شاشة الكمرات هي اللي بتصممها',
  'The drawing, as it stands: the floor is the shape your walls close, and every column, beam and hole on this sheet is in it': 'الرسمة زي ما هي: الأرضية هي الشكل اللي حيطانك بتقفله، وكل عمود وكمرة وفتحة على الشيت دي جواها',
  'The drawing, as it stands: every wall, column, beam and hole on this sheet':
      'الرسمة زي ما هي: كل حيطة وعمود وكمرة وفتحة على الشيت دي',
  'SLAB · the project\'s grid outline': 'البلاطة · محيط شبكة المشروع',
  'The bays are the project\'s: these columns are not a grid, so the drawing sets the walls and not the bays': 'البحور بتاعة المشروع: الأعمدة دي مش شبكة، فالرسمة هي اللي بتحدد الحيطان مش البحور',
  'ALL DIMENSIONS IN mm · tap for what this screen does not do yet':
      'كل الأبعاد بالمليمتر · اضغط تشوف اللي الشاشة دي لسه مش بتعمله',
  'ALL DIMENSIONS IN mm · NOT IN THIS BUILD: slabs · stairs · chained dimensions · properties · DXF and PDF out of this drawing': 'كل الأبعاد بالمليمتر · مش في البيلد ده: بلاطات · سلالم · أبعاد متسلسلة · خصائص · DXF و PDF من الرسمة دي',

  'BEAM above slab · you drew it: the Beams screen designs it':
      'كمرة فوق البلاطة · إنت رسمتها: شاشة الكمرات هي اللي بتصممها',
  'ALL DIMENSIONS IN mm · NOT IN THIS BUILD: slabs · stairs · chained dimensions · properties · PDF out of this drawing': 'كل الأبعاد بالمليمتر · مش في البيلد ده: بلاطات · سلالم · أبعاد متسلسلة · خصائص · PDF من الرسمة دي',
  'the frame holds one beam width, and the members you drew are {0} mm and {1} mm':
      'الإطار شايل عرض كمرة واحد، واللي رسمته {0} مم و{1} مم',
  'the frame now builds {0} mm beams, from the one you drew':
      'الإطار بقى بيبني كمرات {0} مم، من اللي رسمته',
  'saved: the drawing is now in the project {0}':
      'اتحفظ: الرسمة بقت في المشروع {0}',
  '{0} mm square': 'مربع {0} مم',
  'PICK': 'متعدد',
  'PICK {0}': 'متعدد {0}',
  'no project open: the wall is not saved yet':
      'مفيش مشروع مفتوح: الحيطة مش محفوظة',
  'no project open: the column is not saved yet':
      'مفيش مشروع مفتوح: العمود مش محفوظ',
  'no project open: the member is not saved yet':
      'مفيش مشروع مفتوح: العنصر مش محفوظ',
  "THE BUILDING'S WALLS · project and sheet": 'حوائط المبنى · المشروع والشيت',
  'walls': 'حيطة',
  'columns': 'عمود',
  'USE THE DRAWN COLUMNS': 'استخدم أعمدة الرسم',
  'The drawn columns are not a complete grid': 'أعمدة الرسم مش شبكة كاملة',
  'torsion: the closed link carries A_str/s of {0} mm2/mm provided against {1} required, at {2} mm centres': 'الفتل: الكانة المغلقة شايلة A_str/s = {0} mm2/mm مقابل {1} مطلوبة، على مسافات {2} مم',
  'torsion: {0} mm2 of longitudinal steel around the perimeter against {1} mm2 required, at no more than {2} mm apart': 'الفتل: {0} mm2 حديد طولي على المحيط مقابل {1} mm2 مطلوبة، وبمسافة مش أكبر من {2} مم',
  'cl 6-7-2-2-5, Eq [6-59], p.6-70: the central band of the short side carries {0} of the short-direction steel, banded rather than spread evenly. In the strip that is {1} mm²/m against the {2} mm²/m a uniform mesh gives there, {3} more; the steel comes out of the edges, which are over-provided instead.': 'بند 6-7-2-2-5، معادلة [6-59]، ص.6-70: الشريط الأوسط من الضلع القصير شايل {0} من حديد الاتجاه القصير، محزم مش موزع بالتساوي. جوه الشريط ده {1} mm²/m مقابل {2} mm²/m اللي شبكة منتظمة بتديها هناك، أي {3} زيادة؛ والحديد بيتخصم من الأطراف اللي بتبقى مزودة أكتر من اللازم.',
  'cl 6-7-2-2-5, Eq [6-59], p.6-70: the central band of the other side carries {0} of the L-direction steel: {1} mm²/m in the strip against {2} mm²/m spread evenly.': 'بند 6-7-2-2-5، معادلة [6-59]، ص.6-70: الشريط الأوسط من الضلع التاني شايل {0} من حديد اتجاه L: {1} mm²/m جوه الشريط مقابل {2} mm²/m موزعة بالتساوي.',
  'Stated as seismic: the critical-region spacing comes from the frame ductility grade, and the two clauses print different numbers - cl 6-8-2-2-2 (limited) caps it at 200 mm, cl 6-8-2-3-1 (adequate) at 150 mm. The rows below carry the one that applies, with its page.': 'معلن إنه مقاوم للزلازل: مسافة المنطقة الحرجة بتيجي من درجة مطيلية الإطار، والبندين بيطبعوا رقمين مختلفين — بند 6-8-2-2-2 (محدودة) بيحدها ب200 مم، وبند 6-8-2-3-1 (كافية) ب150 مم. الصفوف اللي تحت شايلة اللي ينطبق، مع صفحته.',
  'not designed: {0}': 'مش مصمم: {0}',
  'NEAREST': 'الأقرب',
  'more steel': 'حديد أكتر',
  'more concrete': 'خرسانة أكتر',
  'CONTOURS AT A FIXED AXIAL': 'خطوط الكنتور عند حمل محوري ثابت',
  'tap one': 'اضغط واحد',
  'NEAR THE LIMIT': 'قريب من الحد',
  'OUTSIDE, MARGINALLY': 'بره، بفارق ضئيل',
  '{0}% of the capacity is left': 'فاضل {0}% من المقاومة',
  '{0}% over the capacity': 'زيادة {0}% على المقاومة',
  'No column is designed yet: this project has no spans or no storeys. Set the plan and the floors, and every grid point brings its column here.': 'مفيش عمود متصمم لسه: المشروع ده ملوش بحور ولا أدوار. حدد المسقط والأدوار، وكل نقطة في الشبكة هتجيب عمودها هنا.',
  'Concrete structures design': 'تصميم المنشآت الخرسانية',
  'Start a design': 'ابدأ تصميم',
  'The arithmetic is inside the app': 'الحسابات جوه البرنامج',
  'Ask the assistant': 'اسأل المساعد',
  'Founding depth m': 'عمق التأسيس m',
  'Df': 'Df',
  'the founding depth from the drawings': 'عمق التأسيس من الرسومات',
  'never below 80 mm (cl 6-2-1-2-1 item 3 (p.6-4))':
      'مش أقل من 80 مم (بند 6-2-1-2-1 بند فرعي 3 (ص.6-4))',
  'The bays came from the drawn columns': 'البحور جت من الأعمدة المرسومة',
  'Two columns at least are needed for a grid':
      'الشبكة محتاجة عمودين على الأقل',
  '{0} is not on a line with any other column': '{0} مش على خط مع أي عمود تاني',
  'The grid has a hole: {0} of {1} crossings carry a column':
      'في الشبكة فراغ: {0} من {1} تقاطع شايلين عمود',
  'Restore my grid': 'رجع بحوري',
  'from project materials': 'من درجات المشروع',
  'The frame is drawn from the bay, the height and the two sections. The moment and the axial on it are em dashes until the grades and the loads above are numbers.': 'الإطار مرسوم من البحر والارتفاع والقطاعين. والعزم والمحوري عليه شرطات لحد ما الدرجات والأحمال اللي فوق تبقى أرقام.',
  'The three load cases are three frame solutions, so the cases are named and their columns print em dashes until the grades and the loads are entered.': 'حالات التحميل التلاتة تلات حلول للإطار، فالحالات مسماة وأعمدتها بتطبع شرطات لحد ما الدرجات والأحمال تتكتب.',
  'at mid-span, counted on': 'عند منتصف البحر، محسوب على',
  'e and S': 'e و S',
  'clear space e, and centres S = e + b':
      'الفراغ الصافي e، والمسافات S = e + b',
  'cl 4-2-5-3-1: 1.00 x (Mu/Qu) + la = {0} mm against the larger of his ladder {1} mm and the code ld + 0.30d = {2} mm, so {3} mm, {4}; the third-of-steel rule and the 150 mm minimum are not checkable from a cut length': 'بند 4-2-5-3-1: 1.00 × (Mu/Qu) + la = {0} مم مقابل الأكبر من سلمه {1} مم وld الكود + 0.30d = {2} مم، يعني {3} مم، {4}؛ وقاعدة تلت الحديد وحد ال150 مم مش ممكن التحقق منهم من طول قطع.',
  'nothing is scheduled: {0}.': 'مفيش جدول: {0}.',
  'Ld, his ladder: bottom / top': 'Ld، سلمه: سفلي / علوي',
  'ld, cl 4-2-5-3-1': 'ld، بند 4-2-5-3-1',
  'The concrete grade is the project\'s, entered once and read by every element: it is on the slab screen with f_y. Enter it and the flight is designed; nothing here is designed on a default.': 'درجة الخرسانة بتاعة المشروع، بتتكتب مرة وكل عنصر بيقراها: موجودة في شاشة البلاطة مع fy. اكتبها والقلبة هتتصمم؛ ومفيش حاجة هنا بتتصمم على قيمة افتراضية.',
  'The level line on this sheet reads "typical floor": the app has not been given the level this stair serves, so it does not print one. A level on your own S-09 is yours, and if it disagrees with the rise the sheet says so in a note instead of moving the number.': 'سطر المنسوب على اللوحة دي مكتوب «دور متكرر»: التطبيق ماخدش المنسوب اللي السلم ده بيخدمه، فمش بيطبع منسوب. والمنسوب على S-09 بتاعتك بتاعك، ولو اختلف مع الارتفاع اللوحة بتقول كده في ملاحظة بدل ما تحرك الرقم.',
  'Ld is developed from the support face, so the bearing plus this width is the length the landing bars develop into. 0 means the project has not stated one and the anchorage check fails and names it. It comes from the beams in the model, not from a number in the code.': 'Ld بتتحقق من وش الركيزة، فالتحمل زائد العرض ده هو الطول اللي حديد البسطة بيتحقق فيه. و0 يعني المشروع مذكرش قيمة، وفحص التثبيت بيفشل ويسميها. وهي بتيجي من كمرات الموديل، مش من رقم في الكود.',
  'How far the first flight starts below the floor. 0 means no drop: the flight starts at floor level, and the screen says so in words rather than passing a zero as if it were measured. With a drop, the bottom bars turn down into it and their anchorage is vertical, measured from the face of the beam at the drop.': 'القلبة الأولى بتبدأ قد إيه تحت الأرضية. و0 يعني مفيش هبوط: القلبة بتبدأ عند منسوب الأرضية، والشاشة بتقول كده بالكلام بدل ما تعدي صفر كأنه مقيس. ومع الهبوط، حديد السفلي بيتني لتحت جواه وتثبيته رأسي، بيتقاس من وش الكمرة عند الهبوط.',
  'Clear storey height hu': 'الارتفاع الصافي للدور hu',
  'SEISMIC MINIMUM, 6-8-3-3': 'الحد الأدنى الزلزالي، 6-8-3-3',
  'The bar diameter and the spacing of the distributed steel. The clause puts a floor and a cap on both (bar at least 10 mm, spacing at most 200 mm), and a steel percentage fixes neither. A blank field stays blank and the row says what it needs.': 'قطر السيخ ومسافات الحديد الموزع. البند بيحدد حد أدنى وحد أقصى للاتنين (السيخ 10 مم على الأقل، والمسافة 200 مم على الأكثر)، ونسبة الحديد مش بتحدد ولا واحد فيهم. والخانة الفاضية تفضل فاضية والصف يقول محتاج إيه.',
  'vertical bar': 'سيخ رأسي',
  'vertical spacing': 'مسافات رأسية',
  'horizontal bar': 'سيخ أفقي',
  'horizontal spacing': 'مسافات أفقية',
  'end bars, each end': 'أسياخ الطرف، كل طرف',
  'end bar diameter': 'قطر سيخ الطرف',
  // The walls' two refusals: a project that has not entered the grades designs
  // no wall, and the screen says which input is missing rather than drawing a
  // wall on the app's own numbers.
  'No wall is drawn: the project has not entered {0}.':
      'مفيش حيطة مرسومة: المشروع مادخلش {0}.',
  'No closed form for this support arrangement, so the engine is not cross-checked here. The formula on this screen is written for the supports the shape ships with.': 'مفيش صيغة مقفولة لترتيب الركائز ده، فالمحرك مش متقاطع عليه هنا. الصيغة اللي على الشاشة مكتوبة لركائز الشكل زي ما هو جاي.',
  'Envelope over {0} load cases': 'المغلف على {0} حالة تحميل',
  '{0} nodes, {1} members, {2} load cases in the envelope':
      '{0} عقدة، {1} عضو، {2} حالة تحميل في المغلف',
  'Delete the last member': 'امسح آخر عضو',
  'Confirm delete': 'أكد المسح',
  'Influence line: {0} at {1} m on member {2}':
      'خط التأثير: {0} عند {1} م على العضو {2}',
  'Axial': 'محوري',
  'The curve is drawn between the nodes and the section; the peak is read at the section.':
      'المنحنى مرسوم بين العقد والمقطع؛ والقمة بتتقري عند المقطع نفسه.',
  'Peak ordinate {0} m at {1} m along the line':
      'أقصى ترتيبة {0} م عند {1} م على الخط',
  'DRAWN LINE': 'خط مرسوم',
  'Draw a line': 'ارسم خطا',
  'Tap an empty space to place a node. Tap one node, then another, to join them with a member. Tap a node and press Support to change what holds it.': 'دوس في مكان فاضي تحط عقدة. دوس على عقدة وبعدين على تانية تربطهم بعضو. ودوس على عقدة واضغط «الركيزة» تغير اللي شايلها.',
  'Support': 'الركيزة',
  'Put the load on the last member': 'حط الحمل على آخر عضو',
  'no nodes are drawn yet': 'مفيش عقد مرسومة لسه',
  'no members are drawn yet': 'مفيش أعضاء مرسومة لسه',
  'N is zero everywhere: this line carries no axial load, so there is no axial diagram to draw.': 'قوة النون صفر على طول الخط: مفيش حمل محوري مطبق، فمفيش رسمة محورية تترسم.',
  'Q is zero everywhere: this line carries no transverse load, so there is no shear diagram to draw.':
      'قوة القص صفر على طول الخط: مفيش حمل عرضي مطبق، فمفيش رسمة قص تترسم.',
  'M is zero everywhere: this line carries no load, so there is no bending diagram to draw.':
      'عزم الانحناء صفر على طول الخط: مفيش حمل مطبق، فمفيش رسمة عزم تترسم.',
  'No wall is designed: the project has not entered {0}. A wall sized on a grade nobody entered is a wall for another building.': 'مفيش حيطة متصممة: المشروع مادخلش {0}. والحيطة اللي بتتحسب على رتبة محدش دخلها هي حيطة مبنى تاني.',
  // Nine literals the screens already translate and the dictionary did not
  // carry: l10n_keys_test lists them, and each one printed English on an
  // Arabic screen.
  '{0}: {1} - {2}.': '\u2068{0}\u2069: \u2068{1}\u2069 - \u2068{2}\u2069.',
  'the panel': 'البلاطة',
  'the column': 'العمود',
  'the footing': 'القاعدة',
  'clear {0} mm against {1} mm required ({2}, Ø{3}, aggregate {4} mm)': 'الخلوص \u2068{0}\u2069 مم مقابل \u2068{1}\u2069 مم المطلوبة (\u2068{2}\u2069، Ø\u2068{3}\u2069، الركام \u2068{4}\u2069 مم)',
  'PASS cl. 7-3-3-1 item ب: {0}': 'مطابق cl. 7-3-3-1 فقرة ب: \u2068{0}\u2069',
  'FAIL cl. 7-3-3-1 item ب: {0} - the bars as detailed cannot be poured at this spacing': 'غير مطابق cl. 7-3-3-1 فقرة ب: \u2068{0}\u2069 - الأسياخ كما هي مرسومة لا يمكن صبها بهذا التقارب',
  '{0}: no bar in this schedule is at centres, so cl. 7-3-3-1 item ب has no row to check.': '{0}: مفيش سيخ في الجدول ده على مسافات، فبند 7-3-3-1 فقرة ب مش عنده صف يتراجع.',
  '{0} {1}. {2}': '{0} {1}. {2}',
  'per footing, {0} × {1} m': 'لكل قاعدة، {0} × {1} م',
  'Every group is REVIEW for one reason, and it is the cover, not the section: {0} mm provided against the {1} mm \u2068جدول ٢-٢٨\u2069 asks at {2} h. The arithmetic of each section passes; the cover is short.': 'كل مجموعة مراجعة لسبب واحد، وهو الغطاء مش القطاع: {0} مم متوفرة مقابل {1} مم اللي \u2068جدول 2-28\u2069 بيطلبها عند {2} ساعة. حساب كل قطاع بيعدي؛ الغطاء هو الناقص.',
  'Not stated': 'غير مذكور',
  // The source column beside a row: the member and the floor its force is
  // counted on.
  '{0}, a floor': '{0}، الدور',
  // The source column is a third of the sheet wide: the sentence it held
  // wrapped the number onto its own line, so it says the two things it has.
  // The number is the meaning: a row that prints the group and drops the load
  // it carries says nothing. Shortened with a separator, never emptied.
  '{0} carries {1} a floor': '{0} · {1}',
  'Column stirrup spacing': 'تباعد كانات العمود',
  'not asked': 'مش متسأل',
  'Design checks': 'التحقق من التصميم',
  'ECP 203 / 2025 · preliminary, not an execution approval':
      'الكود المصري 203 / 2025 · مبدئي، مش اعتماد تنفيذ',
  'ECP 203 / 2025': 'الكود المصري 203 / 2025',
  'preliminary, not an execution approval': 'مبدئي، مش اعتماد تنفيذ',
  'Coverage': 'التغطية',
  'no limit': 'من غير حد',
  'Review': 'مراجعة',
  'failures': 'راسب',
  'CHECK': 'البند',
  'STATUS': 'الحالة',
  'up to': 'حتى',
  'at least': 'على الأقل',
  'not computed': 'مش محسوب',
  "not designed: the project has set no cap, so no quantity is priced for one. A cap from the engine's sample would be another building's concrete under this bill": 'مش مصمم: المشروع مش كاتب كاب خوازيق، فمفيش كمية متسعرة له. كاب من عيّنة المحرك يبقى خرسانة مبنى تاني تحت فاتورة المشروع ده',
  'not designed: the project has set no combined footing, so no quantity is priced for one':
      'مش مصممة: المشروع مش كاتب قاعدة مشتركة، فمفيش كمية متسعرة لها',
  'not designed: no cap, so no steel is priced for one':
      'مش مصمم: مفيش كاب خوازيق، فمفيش حديد متسعر له',
  'not designed: no cap, so no formwork is priced for one':
      'مش مصمم: مفيش كاب خوازيق، فمفيش شدة خشبية متسعرة له',
  'the lines above, added; a line marked — is a member this project has not designed and adds nothing': 'السطور اللي فوق مجموعها؛ والسطر المعلم ب — عضو المشروع ما صممهوش، وبيضيف صفر',
  'the lines above, added; laps and beam stirrups are in no page of this set, and a line marked — adds nothing': 'السطور اللي فوق مجموعها؛ الوصلات وكانات الكمرات مش في أي صفحة من المجموعة، والسطر المعلم ب — بيضيف صفر',
  'P = {0} kN at {1} m': 'P = {0} kN عند {1} m',
  'w = {0} kN/m from {1} to {2} m': 'w = {0} kN/m من {1} إلى {2} m',
  'M = {0} kNm at {1} m': 'M = {0} kNm عند {1} m',
  'The truss needs at least three joints - you have {0}.':
      'الجمالون محتاج ٣ عقد على الأقل — عندك {0}.',
  'No members: add at least one member.':
      'مفيش أعضاء — ضيف عضو واحد على الأقل.',
  'No valid members: every member has to join two different joints.':
      'مفيش أعضاء صالحة — كل عضو لازم يوصل عقدتين مختلفتين.',
  'two spans': 'بحرين',
  'fixed both ends': 'مثبتة الطرفين',
  'point': 'مركز',
  'distributed': 'موزع',
  'L = {0} m · {1} supports': 'L = {0} m · عدد الركائز {1}',
  'Tap a support to change its type, and a load to select it.':
      'دوس على ركيزة تغير نوعها، وعلى حمل تحدده.',
  'The beam is not stable.': 'الكمرة مش ثابتة.',
  'N = 0 at every section: the beam carries vertical load only, so there is no axial force.':
      'N = 0 في كل مقطع: الكمرة محملة عمودي بس، مفيش قوة محورية.',
  'Shear Q at the section {0} m': 'القص Q عند المقطع {0} m',
  'Moment M at the section {0} m': 'العزم M عند المقطع {0} m',
  'Shear and moment at {0} m': 'القص والعزم عند {0} m',
  'Equilibrium of the left part - the engine gives the same number':
      'اتزان الجزء الشمال — المحرك يعطي نفس الرقم',
  'Method: equilibrium of the part left of the section - the reaction less every load to its left.':
      'الطريقة: اتزان الجزء الشمال من المقطع — رد الفعل ناقص كل حمل على شماله.',
  'Simple beam - the influence line by equation at x* = {0} m':
      'الكمرة البسيطة — خط التأثير بالمعادلة عند x* = {0} m',
  'Shear at support A - the engine at the same position':
      'قص عند الركيزة A — المحرك عند نفس الموضع',
  'Shear at support B - the engine at the same position':
      'قص عند الركيزة B — المحرك عند نفس الموضع',
  'Moment at the section {0} m': 'عزم عند المقطع {0} m',
  'free': 'حر',
  'EXAMPLE - a ready example, not your data': 'مثال جاهز — مش بياناتك',
  'Supports: pin at joint {0} and roller at joint {1} - change them with the two sliders below.':
      'الإسناد: مفصل عند عقدة {0} ورولر عند عقدة {1} — غيرهما من الحالتين تحت.',
  'Return the path to the bottom chord': 'رجع المسار للوتر السفلي',
  'Rejected: {0}': 'مرفوض: {0}',
  '{0} The shape has to be statically determinate (m + r = 2j) before forces or influence lines come out. Change the members or the supports.': '{0} الشكل لازم يكون محدد استاتيكياًً (m + r = 2j) قبل ما تطلع قوى أو خطوط تأثير. عدل الأعضاء أو الإسناد.',
  'free truss · {0} joints · {1} members': 'جمالون حر · {0} عقدة · {1} عضو',
  '{0} truss · {1} members': 'جمالون {0} · {1} عضو',
  'length {0} m': 'طول {0} m',
  'Drag the load along the bottom chord; it snaps to the joints.':
      'اسحب الحمل على الشريط السفلي وهو بينط على العقد.',
  'Joint coordinates: {0} · diagonal length {1} m and its angle {2}°':
      'إحداثيات العقد: {0} · طول القطري {1} m وزاويته {2}°',
  'The truss is not stable.': 'الجمالون مش ثابت.',
  'A unit load travels the joints of the bottom chord, and the value is the member force. Positive = tension, negative = compression. Equilibrium at every joint: {0} kN.': 'حمل وحدة بيتحرك على عقد الشريط السفلي، والقيمة هي قوة العضو. موجب = شد، سالب = ضغط. اتزان كل عقدة: {0} kN.',
  'Free shape: checked by equilibrium at every joint (residual {0} kN) and by the degree of indeterminacy - not by a written closed solution. The shape is statically determinate, and the numbers are as right as the engine.': 'شكل حر: متحقق بالاتزان على كل عقدة (الباقي {0} kN) وبعدد درجات عدم التحديد — مش بحل مغلق مكتوب. الشكل محدد استاتيكياًً، والأرقام صحيحة بقدر ما المحرك صحيح.',
  'Warren is checked by a written closed solution (P/sinθ and P) and by equilibrium.':
      'Warren متحقق بحل مغلق مكتوب (P/sinθ وP) وبالاتزان.',
  'The {0} template is checked by equilibrium (every joint) and by the degree of indeterminacy - not by a written closed solution. The numbers are as right as the engine, and equilibrium alone is not proof.': 'قالب {0} متحقق بالاتزان (كل عقدة) وعدد درجات عدم التحديد — مش بحل مغلق مكتوب. الأرقام صحيحة بقدر ما المحرك صحيح، والاتزان مش إثبات وحيد.',
  'From the app engine, compared with the closed solutions in the automated test.':
      'من محرك التطبيق، ومقارنته بالحلول المغلقة في الاختبار الآلي.',
  'The sliders move: a new load not added yet.':
      'السلايدرين بيحركوا: حمل جديد لسه ما اتضافش.',
  'The sliders move: load number {0}, selected.':
      'السلايدرين بيحركوا: الحمل رقم {0} المحدد.',
  'Load number {0} was added and selected - move it with the slider, or drag it on the drawing.':
      'اتضاف حمل رقم {0} واتحدد — حركه بالسلايدر، أو اسحبه على الرسمة.',
  'Add this load to the beam': 'أضف الحمل ده للكمرة',
  'Add a new load': 'أضف حمل جديد',
  'Joints ({0})': 'العقد ({0})',
  'Every joint has an x and a y. Tap "Tap the drawing to add a joint" and the joint lands exactly where you tapped, and you can drag any joint on the drawing to move it.': 'كل عقدة ليها x و y. دوس على «دوس على الرسمة» وتقدر تضيف عقدة مكان دوسك بالظبط، وتسحب أي عقدة على الرسمة تغير مكانها.',
  'Members ({0})': 'الأعضاء ({0})',
  'Tap the drawing to add a joint': 'دوس على الرسمة يضيف عقدة',
  'The envelope was not computed: {0}': 'المغلف مش اتحسب: {0}',
  'Every span carries its dead and live load. Cases solved: {0}':
      'لكل بحر حمله الدائم والحي. عدد الحالات اللي اتحلت: {0}',
  'Alternating loading needs at least two spans, so the cases here are: dead, and dead + full live.': 'التحميل بالتناوب محتاج بحرين على الأقل، فالحالات هنا: دائم، ودائم + حيّ كامل.',
  'Span {0}': 'البحر {0}',
  'Tap a critical value to see the case that produced it.':
      'دوس على القيمة الحرجة تشوف الحالة اللي أنتجتها بمنحناها.',
  'Open case: {0}': 'الحالة المفتوحة: {0}',
  'This case alone: Mmin = {0} kNm · Mmax = {1} kNm':
      'الحالة دي لوحدها: Mmin = {0} kNm · Mmax = {1} kNm',
  'Every member at once - the largest tension, compression and load position':
      'كل الأعضاء مرة واحدة — أقصى شد وضغط وموضع الحمل',
  'The unit load travels the joints of the bottom chord, and the values are multiplied by the load P = {0} kN. The position is where the load gives the value.': 'حمل الوحدة بيمشي على عقد الشريط السفلي، والقيم مضروبة في الحمل P = {0} kN. الموضع = موضع الحمل اللي بيدي القيمة.',
  'Verification: {0} - every number in the table rests on an influence line computed by the same engine, and no number is without a method.': 'طريقة التحقق: {0} — كل رقم في الجدول مبني على خط تأثير محسوب بنفس المحرك، ومفيش رقم بلا طريقة.',
  'equilibrium at every joint + the degree of indeterminacy':
      'اتزان كل عقدة + درجة عدم التحديد',
  'The matrix solve for the same load - the two numbers have to match':
      'حل المصفوفة لنفس الحمل — الرقمين لازم يتطابقوا',
  'The member influence line - equilibrium at every joint with the load at {0} m':
      'خط تأثير العضو — اتزان كل عقدة عند الحمل على {0} m',
  'Axle train - the moment at the section {0} m':
      'عربة أحمال — العزم عند المقطع {0} m',
  'The trolley moves as one piece: the response at any position is the sum of (axle load x the influence value there). Method: {0}.': 'العربة بتتحرك كوحدة واحدة: استجابة أي موضع = مجموع (حمل المحور × قيمة خط التأثير عنده). الطريقة: {0}.',
  'axle': 'محور',
  'The position shown is where the trolley (its first axle) gives the value, not where the section is - the section is fixed at {0} m.': 'الموضع المكتوب هو موضع العربية (المحور الأول) اللي بيدي القيمة، مش موضع المقطع — المقطع ثابت عند {0} m.',
  'Verification: linear superposition on the moment influence line, and the influence line itself is checked by a closed solution (simple beam: M = PL/4) and by equilibrium - the value here inherits that.': 'طريقة التحقق: تركيب خطي على خط تأثير العزم، وخط التأثير نفسه متحقق بحل مغلق (كمرة بسيطة: M = PL/4) وبالاتزان — القيمة هنا بتورث تحققه.',
  'Support {0}': 'الركيزة {0}',
  'degree of indeterminacy': 'درجة عدم التحديد',
  'Section cut': 'مقطع',
  'Drag the load': 'اسحب الحمل',
  'Selected': 'محدد',
  'blue = tension (+) · orange = compression (−)':
      'أزرق = شد (+) · برتقالي = ضغط (−)',
  'a written closed solution (P/sinθ and P) + equilibrium at every joint':
      'حل مغلق مكتوب (P/sinθ وP) + اتزان كل عقدة',
  'Beams tab guide': 'دليل تبويب الكمرات',
  'N · Q · M and the influence lines': 'N · Q · M وخطوط التأثير',
  '1) Pick the support type 2) Pick the load type and place it 3) Tap "Add" 4) Pick the load from the list and move it with the slider, or drag it on the drawing.': '1) اختار نوع الركيزة 2) اختار نوع الحمل وحطه 3) دوس «أضف» 4) اختار الحمل من اللستة وحركه بالسلايدر أو اسحبه على الرسمة.',
  'Simply supported, cantilever, two spans, three or four spans, or fixed both ends. This is what sets the beam shape and the number of reactions.': 'بسيطة، كابولي، بحرين، 3 أو 4 بحور، أو مثبتة الطرفين. ده اللي بيحدد شكل الكمرة وعدد ردود الأفعال.',
  'Point, distributed, or moment. The shape follows the type: distributed asks for a length, moment asks for its value.': 'مركز، موزع، أو عزم. الشكل بيتغير مع النوع: الموزع بيسأل عن طول، والعزم عن قيمته.',
  'The drawing is the control panel': 'الرسمة هي لوحة التحكم',
  'Tap any support to change its type on its own. Tap an added load to select it. Drag the selected load along the beam and it moves, and the numbers follow the drag.': 'دوس على أي ركيزة تغير نوعها لوحدها. دوس على حمل مضااف تحدده. اسحب الحمل المحدد على الكمرة يتحرك مكانه، والأرقام بتتغير مع السحب.',
  'The slider and the box': 'السلايدر والخانة',
  'Every value has a slider and a box beside it: the slider moves it as you drag, and the box writes the number exactly. Both are the same value.': 'كل قيمة ليها شريط وخانة جنبه: الشريط بيحركها وهو بيتحرك، والخانة بتكتب الرقم بالظبط. الاتنين نفس القيمة.',
  'It turns the load on the sliders into a fixed load on the beam, and selects it at once. After that the sliders edit the selected load instead of making a new one.': 'بيحول الحمل اللي على السلايدرات لحمل ثابت على الكمرة، وبيحدده فورا. السلايدرات بعد كده بتعدل الحمل المحدد، مش بتعمل حمل جديد.',
  'The load list': 'لستة الأحمال',
  'Every added load sits under the drawing: tap it to select it (it takes a colour on the drawing), and "delete" removes it. The slider edits only the selected one.': 'كل حمل مضااف تحت الرسمة: دوس عليه يحدده (بيتلون على الرسمة)، و«حذف» بيشيله. السلايدر بيعدل اللي محدد بس.',
  'The reading section': 'مقطع القراءة',
  'The slider sets where the shear and the moment are read, and the dashed line on the drawing is the same place.': 'السلايدر بيحدد مكان قراءة القص والعزم، والخط المتقطع على الرسمة هو نفسه.',
  'The diagrams and the influence lines': 'المخططات وخطوط التأثير',
  'M and Q under the drawing, and the influence lines under them: a unit load travelling the span, each drawing at its own scale.': 'M و Q تحت الرسمة، وتحتها خطوط التأثير: حمل وحدة بيتحرك على البحر، وكل رسمة بمقياسها.',
  'The load cases': 'حالات التحميل',
  'Every span carries its dead and live load, and the envelope gathers the cases and gives the largest and the smallest value.':
      'لكل بحر حمله الدائم والحي، والمغلف بيجمع الحالات ويطلع أقصى وأقل قيمة.',
  'The beam carries vertical load only, so N = 0 at every section.':
      'الكمرة محملة عمودي بس، ف N = 0 في كل مقطع.',
  'Pin and roller give the same numbers in a beam with vertical loads; the difference shows in the frame.': 'المفصلية والبعجل بيدوا نفس الأرقام في كمرة بأحمال رأسية؛ الفرق بيظهر في الإطار.',
  'Trusses tab guide': 'دليل تبويب الجمالونات',
  'Joints and members · tension and compression · influence lines':
      'عقد وأعضاء · قوى شد وضغط · خطوط تأثير',
  '1) Pick the shape or build a free truss 2) Add the joints 3) Connect the members 4) Set the pin and the roller - and the numbers come out on their own.': '1) اختار الشكل أو ابني جمالون حر 2) ضيف العقد 3) وصل الأعضاء 4) حدد المفصل والرولر — والأرقام تطلع لوحدها.',
  'Warren, Pratt, Howe or free. The ready shapes change by the number of panels and by their length and height on the sliders.': 'وارن أو برات أو هو أو «حر». الأشكال الجاهزة بتتغير بعدد البنلات وطولها وارتفاعها بالسلايدرات.',
  'Joints': 'العقد',
  'Every joint has an x box and a y box. There is no line where you write coordinates: you can type the two numbers, or tap the drawing to add a joint where you tapped.': 'كل عقدة ليها خانة x وخانة y. مفيش سطر بتكتب فيه إحداثيات: تقدر تكتب الرقمين، أو تدوس على الرسمة تضيف عقدة في المكان اللي دوست عليه.',
  'Members': 'الأعضاء',
  'Every member runs from joint to joint, from two lists. "Delete" removes the member, and joints left unconnected stay visible.': 'كل عضو من عقدة لعقدة، من قايمتين. «امسح» بيشيل العضو، والعقد اللي مش متوصلة بتفضل ظاهرة.',
  'Supports': 'الإسناد',
  'The pin and the roller are set by joint. If both sit on the same joint or on the same vertical, the screen says why and gives no numbers.': 'المفصل والرولر بيتحددوا بالعقدة. لو الاتنين على نفس العقدة أو على نفس الرأسي، الشاشة بتقول السبب ومابتطلعش أرقام.',
  'The unit load path': 'مسار حمل الوحدة',
  'The influence line is read on a path: the bottom chord by default, or from joint to joint with the two sliders.': 'خط التأثير بيتقرأ على مسار: الوتر السفلي افتراضيا، أو من عقدة لعقدة بالسلايدرين.',
  'The forces': 'القوى',
  'Every member in its colour: tension or compression, with the number on the member itself. The member table under them gives the largest tension and the largest compression.': 'كل عضو بلونه: شد أو ضغط، والرقم على العضو نفسه. وجدول الأعضاء تحتهم بأقصى شد وأقصى ضغط.',
  'A free truss has to be statically determinate (m + r = 2j) before numbers come out.': 'الجمالون الحر لازم يكون محدد استاتيكياًً (m + r = 2j) قبل ما تطلع أرقام.',
  'A joint added from the drawing takes the place you tapped, so it moves as you draw.':
      'العقد اللي بتتضاف من الرسمة بتاخد مكان الدوسة نفسه، فتتحرك زي ما ترسم.',
  'Frame tab guide': 'دليل تبويب الإطار',
  'Joints, members and sections': 'عقد وأعضاء ومقاطع',
  '1) Tap a joint or a member on the drawing 2) Change the support, the load or the size from the card that appears 3) Drag the joint itself if you want to change the shape.': '1) دوس على عقدة أو عضو في الرسمة 2) غير الإسناد أو الحمل أو المقاس من الكارت اللي بيظهر 3) اسحب العقدة نفسها لو عايز تغير الشكل.',
  'The joint': 'العقدة',
  'Tap a joint: you set its support (fixed, pin, roller, none) and its vertical load.':
      'دوس على عقدة: تختار إسنادها (مثبتة، مفصلية، بعجل، بدون) وحملها الرأسي.',
  'The member': 'العضو',
  'Tap a member: its width and depth on the sliders, its length and angle by typing. Splitting the member from the drawing adds a joint on the member itself.': 'دوس على عضو: عرضه وعمقه بالسلايدرات، وطوله وزاويته بالكتابة. تقسيم العضو من الرسمة بيضيف عقدة على العضو نفسه.',
  '"Example frame" brings back the default shape, and "delete member" and "delete joint" remove the one you selected.': '«مثال إطار» بيرجع الشكل الافتراضي، و«امسح العضو» و«امسح العقدة» بيشيلوا اللي انت محدد.',
  'The slab thickness and the sections: every value has a slider and a box, and both are the same number.':
      'سماكة البلاطة والمقاطع: كل قيمة ليها شريط وخانة، والاتنين نفس الرقم.',
  'Building frame tab guide': 'دليل تبويب فريم المبنى',
  'A frame line from the project data': 'خط إطار من بيانات المشروع',
  '1) Pick the X or Y axis 2) Pick the frame line 3) Pick the column base - and the rest is read from the project.': '1) اختار المحور X أو Y 2) اختار خط الإطار 3) اختار قاعدة الأعمدة — والباقي بيتقرا من المشروع.',
  'The axis and the line': 'المحور والخط',
  'Every frame line comes from the project data: the spans and the levels from the project screen, not typed here.': 'كل خط إطار من بيانات المشروع: البحور والمناسيب من شاشة المشروع، مش مكتوبة هنا.',
  'The column base': 'قاعدة الأعمدة',
  'Fixed or pinned. This sets the base moments and how the moments are shared onto the beams.':
      'مثبت أو مفصلي. ده اللي بيحدد عزوم القاعدة وتوزيع العزوم على الكمرات.',
  'The sections': 'المقاطع',
  'The column and beam sections come from the design engine itself, so the frame solves with the section the sheet designs with.': 'مقاطع الأعمدة والكمرات من محرك التصميم نفسه، فالفريم بيحل بالمقطع اللي الشيت بيصمم بيه.',
  'The numbers': 'الأرقام',
  'The total load, Σ base reactions, the difference and the largest moment - with the rest of the equilibrium.':
      'الحمل الكلي، Σ ردود القواعد، الفرق، وأقصى عزم — مع باقي الاتزان.',
  'The screen needs an open project with its dimensions; without one it says "missing inputs".':
      'الشاشة بتحتاج مشروع مفتوح بأبعاده؛ من غيره بتقول «مدخلات ناقصة».',
  'Hall frame tab guide': 'دليل تبويب إطار القاعة',
  'One span · the connection type from the soil':
      'بحر واحد · نوع الوصلة من التربة',
  '1) Pick the soil 2) Pick the system, the type and the slope 3) Move the span and the height - and the depth and the connection are computed.': '1) اختار التربة 2) اختار النظام والنوع والميل 3) حرك البحر والارتفاع — والعمق والوصلة بيتحسبوا.',
  'Weak or stiff: it suggests the connection type and the system, and the decision shows in the line under it.':
      'ضعيفة أو صلبة: بترشح نوع الوصلة والنظام، والقرار بيظهر في سطر تحتها.',
  'The system': 'النظام',
  'An ordinary frame or an independent rigid frame (monolithic). Monolithic forces a fixed base.':
      'إطار عادي أو جاسئ مستقل (مونوليث). المونوليث بيفرض قاعدة مثبتة.',
  'The type and the slope': 'النوع والميل',
  'The number of hinges, and whether the span is level or sloping. The ratio applies to the sloping span L′.': 'عدد المفاصل، والبحر أفقي أو مايل. البحر المايل L′ هو اللي النسبة بتتطبق عليه.',
  'The dimensions': 'الأبعاد',
  'The apex height, the span, the column height, the secondary-beam bay: all of them on the slider and the box.': 'ارتفاع القمة، البحر، ارتفاع العمود، بحرة الكمرات الثانوية: كلها بالسلايدر والخانة.',
  'The depth and the connection': 'العمق والوصلة',
  'The beam depth and the column depth come from the ratio, and you can pin them or change them.':
      'عمق الكمرة وعمق العمود بيتحسبوا من النسبة، وتقدر تثبتهم أو تغيرهم.',
  'Hall frame - the type from the soil, the depth from the ratio':
      'إطار القاعة — النوع من التربة، والعمق من النسبة',
  'Soil': 'التربة',
  'weak (clay)': 'ضعيفة (طفلة)',
  'no data': 'مفيش بيانات',
  'stiff': 'صلبة',
  'The lecture picks for {0} and a span of {1} m: {2} - {3} ({4})':
      'المحاضرة تختار ل{0} وبحر {1} م: {2} — {3} ({4})',
  'ordinary frame': 'إطار عادي',
  'independent rigid frame (monolithic)': 'جاسئ مستقل (مونوليث)',
  'Monolithic forces a fixed base, so the type is "fixed" - choosing another type leaves the monolithic system.': 'المونوليث يفرض قاعدة مثبتة، فالنوع «مثبت» — اختيار نوع تاني بيخرج من نظام المونوليث.',
  'three-hinged': '3 مفاصل',
  'two-hinged': '2 مفصلي',
  'level': 'أفقي',
  'sloping': 'مايل',
  'Apex height': 'ارتفاع القمة',
  'The sloping span L′ = {0} m, and the ratio applies to it, not to the level span (lecture 8, p 7)': 'البحر المايل L′ = {0} م، والنسبة بتتطبق عليه لا على البحر الأفقي (محاضرة 8 ص 7)',
  'Column height': 'ارتفاع العمود',
  'Secondary-beam bay': 'بحرية الكمرات الثانوية',
  'A choice that goes against the soil/span': 'اختيار يخالف التربة/البحر',
  'Source: {0}': 'المصدر: {0}',
  'The depth from the span': 'العمق من البحر',
  'The ratio {0} ({1}) on {2} m: the depth runs from ⁦{3}⁩ to ⁦{4}⁩ mm.':
      'النسبة {0} ({1}) على {2} م: العمق من ⁦{3}⁩ إلى ⁦{4}⁩ مم.',
  'Chosen beam depth': 'عمق الكمرة المختار',
  'Chosen column depth': 'عمق العمود المختار',
  'Load on the beam': 'الحمل على الكمرة',
  'from the area': 'من مساحة',
  '{0} kN/m² × {1} m': '{0} kN/m² × {1} م',
  'Beam depth': 'عمق الكمرة',
  'The chosen depth is below the ratio\'s limit by ⁦{0}⁩ mm - the lecture\'s own example on p 34 took 1.40 m instead of 1.43 m, 28.6 mm below the ratio.': 'العمق المختار أقل من حد النسبة ب⁦{0}⁩ مم — مثال المحاضرة ص 34 نفسه أخذ 1.40 م بدل 1.43 م، أي أقل من النسبة ب28.6 مم.',
  'The beam-to-column connection': 'الوصلة بين الكمرة والعمود',
  'Column depth': 'عمق العمود',
  'The analysis': 'التحليل',
  'Vertical at the base V': 'الرأسي عند القاعدة V',
  'Horizontal thrust H': 'الدفع الأفقي H',
  'Connection moment': 'عزم الوصلة',
  'Crown moment': 'عزم القمة',
  'Crown': 'القمة',
  'Crown height': 'ارتفاع القمة',
  'Inclined span': 'البحر المائل',
  'Largest moment in the beam': 'أقصى عزم في الكمرة',
  'Base moment': 'عزم القاعدة',
  '{0} - {1}': '{0} — {1}',
  'Equilibrium residual ⁦{0}⁩ · total load ⁦{1}⁩ kN · ⁦ΣV = {2}⁩ kN':
      'باقي الاتزان ⁦{0}⁩ · الحمل الكلي ⁦{1}⁩ kN · ⁦ΣV = {2}⁩ kN',
  'The internal forces in every member': 'القوى الداخلية لكل عضو',
  'The member is designed for M and N together (lecture 8, p 14), not for the moment alone: a column ⁦{0}⁩ mm with a moment ⁦{1}⁩ kN·m and an axial force ⁦{2}⁩ kN is not a column with the same moment and no force.': 'العضو بيتصمم على M و N مع بعض (محاضرة 8 ص 14)، مش على العزم لوحده: عمود ⁦{0}⁩ مم بعزم ⁦{1}⁩ kN·m وقوة محورية ⁦{2}⁩ kN غير عمود بنفس العزم من غير قوة.',
  'A monolithic connection - connection design (clause 6-6-2)':
      'وصلة مونوليث — تصميم الوصلات (clause 6-6-2)',
  'The page cited is the PDF page (confirmed), not the printed page: clause 6-6-2 - PDF p. 256 · Table 6-15 - PDF p. 258 · Eq 6-58 - PDF p. 257 · Eq 6-63a/b - PDF p. 282 · Eq 6-64 - PDF p. 283 · Table 4-9 - PDF p. 133.': 'الاستشهاد برقم صفحة الPDF (مؤكد) مش الصفحة المطبوعة: clause 6-6-2 — PDF p. 256 · Table 6-15 — PDF p. 258 · Eq 6-58 — PDF p. 257 · Eq 6-63a/b — PDF p. 282 · Eq 6-64 — PDF p. 283 · Table 4-9 — PDF p. 133.',
  'Connection type': 'نوع الوصلة',
  'type I': 'نوع I',
  'type II (seismic)': 'نوع II (زلازل)',
  'The column': 'العمود',
  'end (roof)': 'منتهي (سطح)',
  'Confinement': 'الحصر',
  'four faces': '4 أوجه',
  'three faces': '3 أوجه',
  'other': 'غير ذلك',
  'λ ({0})': 'λ ({0})',
  'Effective connection width': 'عرض الوصلة الفعال',
  'Connection depth': 'عمق الوصلة',
  'Q_beam (the elastic frame shear)': 'Q_beam (قص الإطار المرن)',
  'Shear capacity': 'قدرة القص',
  'Utilisation on Q_beam': 'استغلال على Q_beam',
  'Q_ujh (the connection steel)': 'Q_ujh (حديد الوصلة)',
  'A_s at the face (provided)': 'A_s عند الوش (provided)',
  '{0} mm²{1}': '{0} مم²{1}',
  'Beam cover of the connection face - the confinement limit is 75%':
      'نسبة تغطية وجه الوصلة بالكمرة — حد الحصر 75٪',
  'type II': 'نوع II',
  'not continuous': 'غير مستمر',
  '{0} - the code table, page 258': '{0} — جدول الكود، صفحة 258',
  'the connection is confined': 'الوصلة محصورة',
  'the connection is not confined': 'الوصلة غير محصورة',
  'the connection type - clause six, page 256':
      'نوع الوصلة — البند السادس، صفحة 256',
  'If the beam were confining, the coefficient kj rises and the ratio changes with the column size - the condition is for each connection, not a general rule.': 'لو الكمرة كانت حاصرة، معامل kj بيزيد، والنسبة بتتغير مع مقاس العمود — الشرط لكل وصلة مش حكم عام.',
  '{0} governs - the critical-region ties, page 282':
      'يحكم {0} — كانات المنطقة الحرجة، صفحة 282',
  'An added condition: at least three longitudinal bars on every face of the column - page 282.':
      'شرط إضافي: 3 أسياخ طولية على الأقل في كل وجه من أوجه العمود — صفحة 282.',
  'the base value before the coefficients': 'الحد الأساسي قبل المعاملات',
  '{0} governs - the connection tie equation, page 282':
      'يحكم {0} — معادلة كانتات الوصلة، صفحة 282',
  'A_st provided = {0} branches φ{1} = {2} mm²{3}':
      'A_st المتاح = {0} أفرع φ{1} = {2} مم²{3}',
  ' - short by {0} mm²': ' — ناقص {0} مم²',
  ' - enough': ' — كافي',
  'Suggested: {0} branches φ{1} = {2} mm²{3} - instead of {4} branches φ{5} ({6} mm²)':
      'المقترح: {0} أفرع φ{1} = {2} مم²{3} — بدل {4} أفرع φ{5} ({6} مم²)',
  ' (or {0} branches φ{1} = {2} mm² - the smallest area that is enough)':
      ' (أو {0} أفرع φ{1} = {2} مم² — أقل مساحة كافية)',
  'a vertical extension of not less than 12φ - the beam hook equation, page 283':
      'امتداد رأسي لا يقل عن 12φ — معادلة خطاف الكمرة، صفحة 283',
  'from the beam engine at the column face, not a new calculation':
      'من محرك الكمرة عند وش العمود، مش حساب جديد',
  'The provided area comes from the beam engine, and the code takes it on from there.':
      'المتاح من محرك الكمرة، والكود بياخد الموضوع.',
  'No bar combination is chosen, so the connection steel is the minimum.':
      'مفيش تركيبة أسياخ مختارة، فحديد الوصلة حد أدنى.',
  'the connection steel equation, page 257': 'معادلة حديد الوصلة، صفحة 257',
  'governed by {0} - {1}': 'محكوم ب {0} — {1}',
  'the smaller of the two - {0}': 'الأصغر من الاثنين — {0}',
  'the beam moment at the column face, from the frame analysis':
      'عزم الكمرة عند وش العمود من تحليل الإطار',
  'The moment on the opposite face is zero - the hall connection has one beam.':
      'العزم على الوش المقابل صفر — وصلة القاعة فيها كمرة واحدة.',
  'the elastic frame shear, not Q_ujh - {0}': 'قص الإطار المرن، مش Q_ujh — {0}',
  'Code check: Q_ujh {0} kN {1} Q_ujmax {2} kN (utilisation {3}) - {4} ({5} · {6})': 'فحص الكود: Q_ujh {0} kN {1} Q_ujmax {2} kN (استغلال {3}) — {4} ({5} · {6})',
  'the connection passes': 'الوصلة تجتاز',
  'the connection does not pass: the column has to be enlarged or the beam steel reduced':
      'الوصلة ما تجتازش: لازم تكبير العمود أو تقليل حديد الكمرة',
  'On the elastic shear: Q_beam {0} is more than {1} kN - the column has to be enlarged or the moment reduced, and the connection is not accepted ({2})': 'على القص المرن: Q_beam {0} أكبر من {1} kN — لازم تكبير العمود أو تقليل العزم، والوصلة لا تعتمد ({2})',
  'The elastic shear (Q_beam): {0} of a capacity of {1} kN (utilisation {2}) - this is an indicator of the elastic shear, not the code check - the check that counts above is Q_ujh against Q_ujmax ({3})': 'القص المرن (Q_beam): {0} من قدرة {1} kN (استغلال {2}) — ده مؤشر على القص المرن مش فحص الكود — الفحص المعتمد فوق هو Q_ujh مقابل Q_ujmax ({3})',
  'On the elastic shear: Q_beam {0} ≤ {1} kN at a utilisation of {2} ({3})':
      'على القص المرن: Q_beam {0} ≤ {1} kN باستغلال {2} ({3})',
  'Qucol (the column shear)': 'Qucol (قص العمود)',
  'The detail on the grades the project holds: fcu {0} and fy {1}':
      'التفصيلة على درجات المشروع: fcu {0} و fy {1}',
  'the code table, page 133{0}': 'جدول الكود، صفحة 133{0}',
  'REVIEW: the hook comes from the assumption "the available is half the column depth", and the real vertical space in a {0} mm beam is more than Ld - the assumption needs a decision: is the bond vertical inside the beam (so it stays straight), or horizontal past the column axis (so it is a hook)?': 'REVIEW: الخطاف ناتج عن افتراض «المتاح = نصف عمق العمود»، والفراغ الرأسي الحقيقي في كمرة {0} مم أكبر من Ld — الافتراض محتاج قرار: هل التماسك رأسي جوه الكمرة (يبقى على استقامة) ولا أفقي بعد محور العمود (يبقى خطاف)؟',
  'The real hinge': 'المفصل الحقيقي',
  'gap ⁦{0}⁩ mm · x = ⁦{1}⁩ mm · e = ⁦{2}⁩ mm - {3}':
      'فراغ ⁦{0}⁩ مم · x = ⁦{1}⁩ مم · e = ⁦{2}⁩ مم — {3}',
  'An allowable-stress method - from the lecture, not used in the design':
      'طريقة إجهادات مسموحة — من المحاضرة، مش مستخدمة في التصميم',
  'The lecture gives allowable stresses for steel of 0.60 fy in compression and shear (lecture 8, p 31). The design in the app is by design strength (the Egyptian code 203), so this number is for reading only and enters no design calculation.': 'المحاضرة تعطي إجهادات مسموحة للحديد 0.60 fy للضغط والقص (محاضرة 8 ص 31). التصميم في البرنامج بالقوة التصميمية (الكود المصري 203)، فالرقم ده للقراءة فقط ولا يدخل في أي حساب تصميم.',
  'The detail needs fcu and fy from the project':
      'التفصيلة محتاجة fcu و fy من المشروع',
  'Project data': 'بيانات المشروع',
  'PROJECT DATA / EVERY NUMBER THE PROJECT HOLDS':
      'بيانات المشروع / كل رقم في المشروع',
  'the building the modules design': 'المبنى اللي الموديولات بتصممه',
  'Spans in X': 'البحور في اتجاه X',
  'Spans in Y': 'البحور في اتجاه Y',
  'Storeys': 'عدد الأدوار',
  'Column side': 'قطاع العمود',
  'The plan': 'المسقط',
  'drawn on the grid': 'مرسوم على الشبكة',
  'LEVELS': 'المناسيب',
  'Benchmark': 'الروبير',
  'Benchmark level': 'منسوب الروبير',
  'Backsight': 'قراية الشعاع الخلفي',
  'Founding depth': 'عمق التأسيس',
  'Ground slope in X': 'ميل الأرض في اتجاه X',
  'Ground slope in Y': 'ميل الأرض في اتجاه Y',
  'MATERIALS AND COVER': 'المواد والغطاء',
  'Concrete f_cu': 'رتبة الخرسانة f_cu',
  'Steel f_y': 'إجهاد الحديد f_y',
  'Nominal maximum size': 'أكبر مقاس اسمي',
  'the project’s own': 'بتاع المشروع',
  'Floor live load': 'الحمل الحيوي للأدوار',
  'Roof live load': 'الحمل الحيوي للسطح',
  'Finishes': 'التشطيبات',
  'Slab thickness on the loads page': 'سماكة البلاطة في صفحة الأحمال',
  'The governorate': 'المحافظة',
  'from the place screen': 'من شاشة المكان',
  'V, q, the pressure': 'V، q، الضغط',
  'zone to the base shear': 'من المنطقة للقص القاعدي',
  'THE SOIL': 'التربة',
  'The ground': 'الأرض',
  'Foundations on piles': 'الأساسات على خوازيق',
  'missing': 'ناقص',
  'no project open': 'مفيش مشروع مفتوح',
  'not saved yet': 'لسه متحفظش',
  'last changed {0}': 'آخر تعديل {0}',
  'COMPLETE': 'كامل',
  '{0} MISSING': 'ناقص {0}',
  '{0} of {1} lines have a value': '{0} من {1} سطر لهم قيمة',
  'Every line above is read from the project, not typed here: a value with a door opens the screen that owns it, and an empty line says it is missing rather than printing a zero nobody entered.': 'كل سطر فوق مقروء من المشروع، مش مكتوب هنا: السطر اللي جنبه سهم بيفتح الشاشة اللي بتعدّله، والسطر الفاضي بيقول إنه ناقص بدل ما يطبع صفر محدش كتبه.',
  'Every number the project holds, each line a door to its screen':
      'كل رقم في المشروع، وكل سطر بيودّي للشاشة اللي بتعدّله',
};

/// A verdict sentence whose first word is the app's own status and whose rest
/// is the sheet's sentence verbatim: the status word is translated, the sheet's
/// words are not touched.
String statusText(String s) {
  // The chip is a word on screen, so it follows the reader's language in both
  // directions. It used to return the Arabic for every status word whatever the
  // language, which is how an all-English screen came to carry «راسب» in its
  // corner, the mirror of the English blocks that stayed in his Arabic Settings.
  if (!isArabic) return tr(s);
  for (final w in const ['FAIL', 'REVIEW', 'PASS', 'OPEN', 'CLEAN', 'EMPTY']) {
    if (s == w) return _statusAr[w] ?? w;
    if (s.startsWith('$w ')) {
      return '${_statusAr[w] ?? w}${s.substring(w.length)}';
    }
  }
  // A state word that is not a verdict ('AS HIS FILE', 'LOCAL') still goes
  // through the dictionary, so a chip is never the one English word on screen.
  return tr(s);
}

/// The status words on their own. 'OPEN' is a button word in the projects list
/// and a status word on a row, and one key cannot carry both meanings.
const Map<String, String> _statusAr = {
  // The column card's two lines: the reason a column needs review, and the
  // building the design is for. Both are read by the engineer before he trusts
  // a size, so both are translated.

  // Added by this branch: the keys train does not carry. Everything else
  // in this file is train's wording, because a merge that keeps the older
  // entry looks successful and silently reverts a correction.
  'this project carries no {0}, so no bar of this element can be designed from it and none is printed. Set the grade in the project, and this schedule fills itself from that one value': 'هذا المشروع لا يحمل \u2068{0}\u2069، فلا يمكن تصميم أي سيخ لهذا العنصر منه ولا يطبع شيء. اضبط الرتبة في المشروع، وهذا الجدول يمتلئ من تلك القيمة وحدها',
  'Group': 'المجموعة',
};

bool get isArabic => AppState.instance.language == 'ar';

/// The word for a punching verdict's state, in the reader's language.
String punchStateWord(PunchState state) => switch (state) {
  PunchState.pass => tr('PASS'),
  PunchState.fail => tr('FAIL'),
  PunchState.review => tr('REVIEW'),
  PunchState.notComputed => tr('NOT COMPUTED'),
};

/// A unit, in the reader's language: the symbol stays Latin, the unit is
/// Arabic. Decided here once instead of at three hundred call sites.
String unitOf(String latin) => isArabic ? (_units[latin] ?? latin) : latin;

const Map<String, String> _units = {
  'kN': 'ك.ن',
  'kN/m': 'ك.ن/م',
  'kN/m²': 'ك.ن/م²',
  'kN/m³': 'ك.ن/م³',
  'kN·m': 'ك.ن·م',
  'kN.m': 'ك.ن·م',
  'kNm': 'ك.ن·م',
  'mm²': 'مم²',
  'mm2': 'مم²',
  'cm²': 'سم²',
  'cm2': 'سم²',
  'm²': 'م²',
  'm³': 'م³',
  'mm': 'مم',
  'cm': 'سم',
  'm': 'م',
  'kg': 'كجم',
  'ton': 'طن',
};

/// The string in the chosen language. English is the key, so a missing entry is
/// the English text and never an empty line.
/// The dictionary itself, read-only, so a test can prove that every long
/// sentence a screen passes to tr() is in it. A missing key falls back to
/// English, which is visible on a render but invisible in a diff: this is the
/// hook that makes the drift catchable.
const Map<String, String> translations = _ar;

String tr(String en) => isArabic ? ltrRefs(_ar[en] ?? en) : en;

/// The one place a two-language pair is chosen for a sentence the dictionary
/// cannot hold: one the engine builds with its own numbers inside it.
///
/// The twin is written beside the sentence, never as a fragment of it, so a
/// screen set to English never draws an Arabic judgement inside an English
/// line. A test walks every call and refuses a pair whose halves are not one
/// sentence each.
String pickText(String ar, String en) => isArabic ? ar : en;

/// A hyphenated number inside an Arabic line.
///
/// This used to wrap every such reference in a bidi isolate (U+2066 ... U+2069)
/// to stop the hyphen between digit groups taking the paragraph's direction and
/// printing 6-2-8-6 for 6-8-2-1. The isolate did keep the order and it also drew
/// a visible mark before every Latin run: rendered at 220 dpi, the meta strip
/// read «⌐12840 kg», and that mark was on every page of every report. A stray
/// glyph makes a reader distrust the document in a way a reordered number does
/// not, so the characters are gone and the layout carries the order instead -
/// Arabic on its own line, numbers on their own line, which is how the
/// vertical-component row already reads.
String ltrRefs(String s) => s;

/// A sentence with slots. `{0}`, `{1}` are filled from [args] after the
/// translation is chosen, so the order of the numbers in Arabic is the order
/// the Arabic sentence wants and not the English one.
String trf(String en, List<String> args) {
  var s = tr(en);
  for (var i = 0; i < args.length; i++) {
    s = s.replaceAll('{$i}', args[i]);
  }
  // The slots are filled after the lookup, so the numbers a caller passes in
  // are covered here rather than at every call site.
  return isArabic ? ltrRefs(s) : s;
}

/// An Arabic name inside a Latin sentence.
///
/// Wrapped in a right-to-left isolate (U+2067 ... U+2069) with a left-to-right
/// mark before each number, to keep "جدول 2-25" from reversing inside a Latin
/// line. The marks drew as visible glyphs on the page, so they are gone: an
/// Arabic name now goes on its own line, and the marks that protected it are
/// not needed. See [ltrRefs].
String arName(String s) => s;

/// A size pair, width × depth, as one left-to-right run: inside an Arabic
/// sentence bidi would otherwise reverse the two numbers against each other and
/// print 450 × 250 for a 250 × 450 section.
/// A formula inside an Arabic sentence: `2R + T = 630 mm` is one
/// left-to-right run, wrapped so bidi cannot split it at a line break and hang
/// the "=" on the wrong side. A formula is read as one thing or not at all.
String expr(String s) => isArabic ? '\u2066$s\u2069' : s;

String sizePair(Object w, Object h) =>
    isArabic ? '\u2066$w × $h\u2069' : '$w × $h';

/// A number, unit or code symbol: kept as it is and isolated so a right-to-left
/// line cannot reorder it.
/// A symbol or equation inside a sentence.
///
/// This used to be wrapped in a bidi isolate (U+2068 ... U+2069). Rendered at
/// 220 dpi that isolate drew a visible mark before every equation, so it is
/// gone; an equation is set on its own line where it needs to stand apart. See
/// [ltrRefs].
String sym(String s) => s;
