/// A small offline glossary of common cosmetic label ingredients. Ingredient
/// names and standard cosmetic functions follow the European Commission's
/// CosIng inventory. Listing an ingredient does not establish regulatory
/// approval, concentration, or finished-product safety.
/// https://single-market-economy.ec.europa.eu/sectors/cosmetics/cosmetic-ingredient-database_en
///
/// The signals used in skin-type notes follow the American Academy of
/// Dermatology's moisturizer and cosmetic mask guidance.
/// https://www.aad.org/public/everyday-care/skin-care-basics/dry/pick-moisturizer
/// https://www.aad.org/public/everyday-care/skin-care-secrets/routine/facial-masks-and-skin-care
enum CosmeticIngredientSignal {
  moisture,
  oilCare,
  fragrance,
  dryingAlcohol,
  exfoliant,
}

class CosmeticIngredientReference {
  const CosmeticIngredientReference(
    this.name,
    this.functionUz, {
    this.aliases = const [],
    this.signal,
  });

  final String name;
  final String functionUz;
  final List<String> aliases;
  final CosmeticIngredientSignal? signal;
}

const cosmeticIngredientCatalog = [
  CosmeticIngredientReference(
    'Aqua',
    'Mahsulotning suvli asosi yoki erituvchi.',
    aliases: [
      'Water',
      'Eau',
      'Aqua/Water',
      'Water/Aqua',
      'Aqua/Water/Eau',
      'Suv',
      'Вода',
    ],
  ),
  CosmeticIngredientReference(
    'Glycerin',
    'Namlikni ushlab turishga yordam beradigan ingredient.',
    aliases: ['Glycerol', 'Glitserin', 'Глицерин'],
    signal: CosmeticIngredientSignal.moisture,
  ),
  CosmeticIngredientReference(
    'Hyaluronic Acid',
    'Namlikni ushlab turishga yordam beradigan ingredient.',
    aliases: ['Gialuron kislotasi', 'Гиалуроновая кислота'],
    signal: CosmeticIngredientSignal.moisture,
  ),
  CosmeticIngredientReference(
    'Sodium Hyaluronate',
    'Namlikni ushlab turuvchi gialuron kislotasi tuzi.',
    aliases: ['Натрия гиалуронат', 'Гиалуронат натрия'],
    signal: CosmeticIngredientSignal.moisture,
  ),
  CosmeticIngredientReference(
    'Hydrolyzed Hyaluronic Acid',
    'Namlikni ushlab turishga yordam beradigan ingredient.',
    signal: CosmeticIngredientSignal.moisture,
  ),
  CosmeticIngredientReference(
    'Ceramide NP',
    'Terining himoya qatlamini qo‘llab-quvvatlovchi lipid.',
    aliases: ['Ceramide 3', 'Церамид NP'],
    signal: CosmeticIngredientSignal.moisture,
  ),
  CosmeticIngredientReference(
    'Ceramide AP',
    'Terining himoya qatlamini qo‘llab-quvvatlovchi lipid.',
    signal: CosmeticIngredientSignal.moisture,
  ),
  CosmeticIngredientReference(
    'Ceramide EOP',
    'Terining himoya qatlamini qo‘llab-quvvatlovchi lipid.',
    signal: CosmeticIngredientSignal.moisture,
  ),
  CosmeticIngredientReference(
    'Panthenol',
    'Teri parvarishida ishlatiladigan provitamin B5.',
    aliases: ['D-Panthenol', 'Pantenol', 'Пантенол'],
    signal: CosmeticIngredientSignal.moisture,
  ),
  CosmeticIngredientReference(
    'Urea',
    'Namlikni ushlab turishda ishlatiladigan ingredient.',
    aliases: ['Мочевина'],
    signal: CosmeticIngredientSignal.moisture,
  ),
  CosmeticIngredientReference(
    'Betaine',
    'Namlikni ushlab turuvchi ingredient.',
  ),
  CosmeticIngredientReference('Trehalose', 'Namlikni ushlab turuvchi shakar.'),
  CosmeticIngredientReference(
    'Propanediol',
    'Erituvchi va namlikni ushlab turuvchi ingredient.',
  ),
  CosmeticIngredientReference(
    'Propylene Glycol',
    'Erituvchi va namlikni ushlab turuvchi ingredient.',
  ),
  CosmeticIngredientReference(
    'Butylene Glycol',
    'Erituvchi va namlikni ushlab turuvchi ingredient.',
  ),
  CosmeticIngredientReference(
    'Pentylene Glycol',
    'Namlikni ushlab turuvchi ingredient va erituvchi.',
  ),
  CosmeticIngredientReference(
    '1,2-Hexanediol',
    'Erituvchi va namlikni ushlab turuvchi ingredient.',
  ),
  CosmeticIngredientReference(
    'Caprylyl Glycol',
    'Namlikni ushlab turuvchi va terini yumshatuvchi ingredient.',
  ),
  CosmeticIngredientReference(
    'Allantoin',
    'Terini parvarish qilish uchun ishlatiladigan ingredient.',
    aliases: ['Аллантоин'],
  ),
  CosmeticIngredientReference(
    'Aloe Barbadensis Leaf Juice',
    'Terini parvarish qilish uchun ishlatiladigan aloe sharbati.',
    aliases: ['Aloe Vera Juice', 'Aloe Vera'],
  ),
  CosmeticIngredientReference(
    'Centella Asiatica Extract',
    'Terini parvarish qilish uchun ishlatiladigan o‘simlik ekstrakti.',
    aliases: ['Centella Asiatica Leaf Extract', 'Centella Asiatica'],
  ),
  CosmeticIngredientReference(
    'Camellia Sinensis Leaf Extract',
    'Terini parvarish qilish uchun ishlatiladigan choy bargi ekstrakti.',
    aliases: ['Green Tea Extract'],
  ),
  CosmeticIngredientReference(
    'Avena Sativa Kernel Flour',
    'Terini parvarish qilishda ishlatiladigan suli uni.',
    aliases: ['Colloidal Oatmeal', 'Oat Kernel Flour'],
  ),
  CosmeticIngredientReference(
    'Niacinamide',
    'Teri parvarishida, jumladan yog‘li jiloga mo‘ljallangan mahsulotlarda ishlatiladigan B3 vitamini shakli.',
    aliases: ['Nicotinamide', 'Niasinamid', 'Ниацинамид'],
    signal: CosmeticIngredientSignal.oilCare,
  ),
  CosmeticIngredientReference(
    'Kaolin',
    'Yog‘ va namlikni yutuvchi gil.',
    signal: CosmeticIngredientSignal.oilCare,
  ),
  CosmeticIngredientReference(
    'Bentonite',
    'Yog‘ va namlikni yutuvchi gil.',
    signal: CosmeticIngredientSignal.oilCare,
  ),
  CosmeticIngredientReference(
    'Silica',
    'Yutuvchi modda va mahsulot teksturasiga ta’sir qiluvchi ingredient.',
  ),
  CosmeticIngredientReference(
    'Zinc PCA',
    'Teri parvarishi va yog‘li jiloni boshqarish mahsulotlarida ishlatiladi.',
  ),
  CosmeticIngredientReference(
    'Squalane',
    'Terini yumshatuvchi lipid.',
    aliases: ['Сквалан'],
  ),
  CosmeticIngredientReference('Squalene', 'Terini yumshatuvchi lipid.'),
  CosmeticIngredientReference(
    'Dimethicone',
    'Tekis suriladigan tekstura beruvchi silikon.',
    aliases: ['Диметикон'],
  ),
  CosmeticIngredientReference(
    'Caprylic/Capric Triglyceride',
    'Terini yumshatuvchi va tekstura beruvchi ingredient.',
  ),
  CosmeticIngredientReference(
    'Petrolatum',
    'Terini qoplab, namlik yo‘qolishini kamaytirishga yordam beradi.',
    aliases: ['Petroleum Jelly', 'Вазелин'],
  ),
  CosmeticIngredientReference(
    'Paraffinum Liquidum',
    'Terini yumshatuvchi mineral moy.',
    aliases: ['Mineral Oil', 'Liquid Paraffin'],
  ),
  CosmeticIngredientReference(
    'Butyrospermum Parkii Butter',
    'Terini yumshatuvchi shi moyi.',
    aliases: ['Shea Butter'],
  ),
  CosmeticIngredientReference(
    'Cocos Nucifera Oil',
    'Terini yumshatuvchi kokos moyi.',
    aliases: ['Coconut Oil'],
  ),
  CosmeticIngredientReference(
    'Helianthus Annuus Seed Oil',
    'Terini yumshatuvchi kungaboqar urug‘i moyi.',
    aliases: ['Sunflower Seed Oil'],
  ),
  CosmeticIngredientReference(
    'Tocopherol',
    'Mahsulotda antioksidant sifatida ishlatiladigan E vitamini shakli.',
    aliases: ['Vitamin E', 'Токоферол'],
  ),
  CosmeticIngredientReference(
    'Tocopheryl Acetate',
    'Teri parvarishida ishlatiladigan E vitamini hosilasi.',
  ),
  CosmeticIngredientReference(
    'Ascorbic Acid',
    'Kosmetika tarkibidagi C vitamini va antioksidant.',
    aliases: ['Vitamin C', 'Аскорбиновая кислота'],
  ),
  CosmeticIngredientReference(
    'Ascorbyl Glucoside',
    'Antioksidant sifatida ishlatiladigan C vitamini hosilasi.',
  ),
  CosmeticIngredientReference(
    'Sodium Ascorbyl Phosphate',
    'Antioksidant sifatida ishlatiladigan C vitamini hosilasi.',
  ),
  CosmeticIngredientReference(
    'Cetearyl Alcohol',
    'Mahsulotni quyuqlashtiruvchi va yumshatuvchi yog‘li spirt.',
  ),
  CosmeticIngredientReference(
    'Cetyl Alcohol',
    'Mahsulotning teksturasini barqarorlashtiruvchi yog‘li spirt.',
  ),
  CosmeticIngredientReference(
    'Stearyl Alcohol',
    'Mahsulotning teksturasini barqarorlashtiruvchi yog‘li spirt.',
  ),
  CosmeticIngredientReference(
    'Glyceryl Stearate',
    'Mahsulotning suvli va yog‘li qismlarini aralashtirishga yordam beradi.',
  ),
  CosmeticIngredientReference(
    'PEG-100 Stearate',
    'Mahsulotning suvli va yog‘li qismlarini aralashtirishga yordam beradi.',
  ),
  CosmeticIngredientReference(
    'Polysorbate 20',
    'Mahsulot tarkibidagi moddalarni aralashtirishga yordam beradi.',
  ),
  CosmeticIngredientReference(
    'Polysorbate 60',
    'Mahsulot tarkibidagi moddalarni aralashtirishga yordam beradi.',
  ),
  CosmeticIngredientReference(
    'Cetearyl Glucoside',
    'Mahsulotning suvli va yog‘li qismlarini aralashtirishga yordam beradi.',
  ),
  CosmeticIngredientReference(
    'Sorbitan Stearate',
    'Mahsulotning suvli va yog‘li qismlarini aralashtirishga yordam beradi.',
  ),
  CosmeticIngredientReference(
    'Xanthan Gum',
    'Mahsulotni quyuqlashtiruvchi modda.',
    aliases: ['Ксантановая камедь'],
  ),
  CosmeticIngredientReference(
    'Carbomer',
    'Mahsulotni quyuqlashtiruvchi polimer.',
  ),
  CosmeticIngredientReference(
    'Acrylates/C10-30 Alkyl Acrylate Crosspolymer',
    'Mahsulotni quyuqlashtiruvchi polimer.',
  ),
  CosmeticIngredientReference(
    'Hydroxyethylcellulose',
    'Mahsulotni quyuqlashtiruvchi modda.',
  ),
  CosmeticIngredientReference(
    'Phenoxyethanol',
    'Mahsulotni mikroorganizmlardan himoya qilishda ishlatiladigan konservant.',
    aliases: ['Феноксиэтанол'],
  ),
  CosmeticIngredientReference(
    'Sodium Benzoate',
    'Mahsulot tarkibidagi konservant.',
    aliases: ['Бензоат натрия'],
  ),
  CosmeticIngredientReference(
    'Potassium Sorbate',
    'Mahsulot tarkibidagi konservant.',
    aliases: ['Сорбат калия'],
  ),
  CosmeticIngredientReference(
    'Ethylhexylglycerin',
    'Teri parvarishida va konservant ta’sirini qo‘llashda ishlatiladi.',
  ),
  CosmeticIngredientReference(
    'Disodium EDTA',
    'Metall ionlarini bog‘lab, mahsulot barqarorligiga yordam beradi.',
  ),
  CosmeticIngredientReference(
    'Citric Acid',
    'Kislotalikni sozlashda keng ishlatiladigan ingredient.',
    aliases: ['Лимонная кислота'],
  ),
  CosmeticIngredientReference(
    'Sodium Citrate',
    'Mahsulot kislotaligini barqarorlashtirishga yordam beradi.',
  ),
  CosmeticIngredientReference(
    'Sodium Hydroxide',
    'Mahsulot kislotaligini sozlashda ishlatiladi.',
  ),
  CosmeticIngredientReference(
    'Tromethamine',
    'Mahsulot kislotaligini sozlashda ishlatiladi.',
  ),
  CosmeticIngredientReference(
    'Sodium Lauryl Sulfate',
    'Mahsulotda yuvuvchi va ko‘pirtiruvchi ingredient.',
    aliases: ['SLS'],
  ),
  CosmeticIngredientReference(
    'Sodium Laureth Sulfate',
    'Mahsulotda yuvuvchi va ko‘pirtiruvchi ingredient.',
    aliases: ['SLES'],
  ),
  CosmeticIngredientReference(
    'Cocamidopropyl Betaine',
    'Yuvuvchi va ko‘pirtiruvchi ingredient.',
  ),
  CosmeticIngredientReference('Decyl Glucoside', 'Yuvuvchi ingredient.'),
  CosmeticIngredientReference('Coco-Glucoside', 'Yuvuvchi ingredient.'),
  CosmeticIngredientReference(
    'Poloxamer 184',
    'Yuvuvchi va mahsulot tarkibini aralashtiruvchi ingredient.',
  ),
  CosmeticIngredientReference(
    'Sodium Chloride',
    'Mahsulotning quyuqligini sozlashda ishlatiladigan tuz.',
  ),
  CosmeticIngredientReference(
    'Zinc Oxide',
    'Quyoshdan himoyalovchi vositalarda mineral filtr sifatida ishlatiladi.',
    aliases: ['CI 77947', 'Оксид цинка'],
  ),
  CosmeticIngredientReference(
    'Titanium Dioxide',
    'Mineral UV filtri yoki oq pigment sifatida ishlatilishi mumkin.',
    aliases: ['CI 77891', 'Диоксид титана'],
  ),
  CosmeticIngredientReference(
    'Butyl Methoxydibenzoylmethane',
    'Quyoshdan himoyalovchi vositalarda ishlatiladigan UV filtri.',
    aliases: ['Avobenzone'],
  ),
  CosmeticIngredientReference(
    'Octocrylene',
    'Quyoshdan himoyalovchi vositalarda ishlatiladigan UV filtri.',
  ),
  CosmeticIngredientReference(
    'Ethylhexyl Methoxycinnamate',
    'Quyoshdan himoyalovchi vositalarda ishlatiladigan UV filtri.',
    aliases: ['Octinoxate'],
  ),
  CosmeticIngredientReference(
    'Parfum',
    'Mahsulotga hid beruvchi xushbo‘y aralashma.',
    aliases: [
      'Fragrance',
      'Parfum/Fragrance',
      'Fragrance/Parfum',
      'Ароматизатор',
      'Отдушка',
    ],
    signal: CosmeticIngredientSignal.fragrance,
  ),
  CosmeticIngredientReference(
    'Limonene',
    'Xushbo‘y ingredient.',
    signal: CosmeticIngredientSignal.fragrance,
  ),
  CosmeticIngredientReference(
    'Linalool',
    'Xushbo‘y ingredient.',
    signal: CosmeticIngredientSignal.fragrance,
  ),
  CosmeticIngredientReference(
    'Citral',
    'Xushbo‘y ingredient.',
    signal: CosmeticIngredientSignal.fragrance,
  ),
  CosmeticIngredientReference(
    'Geraniol',
    'Xushbo‘y ingredient.',
    signal: CosmeticIngredientSignal.fragrance,
  ),
  CosmeticIngredientReference(
    'Eugenol',
    'Xushbo‘y ingredient.',
    signal: CosmeticIngredientSignal.fragrance,
  ),
  CosmeticIngredientReference(
    'Lavandula Angustifolia Oil',
    'Xushbo‘y lavanda efir moyi.',
    aliases: ['Lavender Oil'],
    signal: CosmeticIngredientSignal.fragrance,
  ),
  CosmeticIngredientReference(
    'Alcohol Denat.',
    'Yog‘li spirtlardan farqli, uchuvchan erituvchi.',
    aliases: ['Denatured Alcohol', 'SD Alcohol 40-B', 'Денатурированный спирт'],
    signal: CosmeticIngredientSignal.dryingAlcohol,
  ),
  CosmeticIngredientReference(
    'Alcohol',
    'Uchuvchan erituvchi.',
    aliases: ['Ethanol', 'Ethyl Alcohol', 'Этанол'],
    signal: CosmeticIngredientSignal.dryingAlcohol,
  ),
  CosmeticIngredientReference(
    'Isopropyl Alcohol',
    'Uchuvchan erituvchi.',
    aliases: ['Isopropanol'],
    signal: CosmeticIngredientSignal.dryingAlcohol,
  ),
  CosmeticIngredientReference(
    'Benzyl Alcohol',
    'Erituvchi, konservant yoki xushbo‘y ingredient sifatida ishlatilishi mumkin.',
  ),
  CosmeticIngredientReference(
    'Glycolic Acid',
    'Terini eksfoliatsiya qilish uchun ishlatiladigan AHA.',
    aliases: ['Гликолевая кислота'],
    signal: CosmeticIngredientSignal.exfoliant,
  ),
  CosmeticIngredientReference(
    'Lactic Acid',
    'Kislotalikni sozlashda va eksfoliatsiyada ishlatilishi mumkin.',
    aliases: ['Молочная кислота'],
    signal: CosmeticIngredientSignal.exfoliant,
  ),
  CosmeticIngredientReference(
    'Salicylic Acid',
    'Terini eksfoliatsiya qilish uchun ishlatiladigan BHA.',
    aliases: ['Салициловая кислота'],
    signal: CosmeticIngredientSignal.exfoliant,
  ),
  CosmeticIngredientReference(
    'Mandelic Acid',
    'Terini eksfoliatsiya qilish uchun ishlatiladigan AHA.',
    signal: CosmeticIngredientSignal.exfoliant,
  ),
  CosmeticIngredientReference(
    'Retinol',
    'A vitaminining kosmetika tarkibida uchraydigan shakli.',
    aliases: ['Ретинол'],
  ),
];
