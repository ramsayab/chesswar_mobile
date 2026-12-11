import 'dart:math';

enum CustomPowerId {
  confusedPawn,
  blinkKnight,
  superRook,
  undyingKing,
  omniQueen,
  greyBishop,
}

class CustomPower {
  final CustomPowerId id;
  final String name;
  final String shortDescription;
  final String description;

  const CustomPower({
    required this.id,
    required this.name,
    required this.shortDescription,
    required this.description,
  });

  static const all = <CustomPower>[
    CustomPower(
      id: CustomPowerId.confusedPawn,
      name: 'Confused Pawn',
      shortDescription: 'Semua pion putih dapat mundur',
      description:
          'Semua pion putih dapat bergerak mundur satu petak ke petak kosong. Pion hitam tetap bergerak dengan aturan standar dan Raja putih tidak boleh dibiarkan dalam skak.',
    ),
    CustomPower(
      id: CustomPowerId.blinkKnight,
      name: 'Blink Knight',
      shortDescription: 'Semua kuda putih punya lompatan panjang',
      description:
          'Semua kuda putih mendapat lompatan tambahan dengan pola 2×4 atau 4×2, tanpa terhalang bidak. Kuda hitam tetap bergerak dengan aturan standar.',
    ),
    CustomPower(
      id: CustomPowerId.superRook,
      name: 'Super Rook',
      shortDescription: 'Semua benteng mendapat diagonal maju',
      description:
          'Semua benteng putih tetap bergerak lurus seperti biasa dan mendapat langkah diagonal satu petak ke arah depan. Benteng hitam tetap bergerak dengan aturan standar.',
    ),
    CustomPower(
      id: CustomPowerId.undyingKing,
      name: 'Undying King',
      shortDescription: 'Raja mulai dengan 2 nyawa',
      description:
          'Raja putih memiliki 2 nyawa. Selama masih 2 nyawa, Raja boleh bergerak ke petak yang diserang. Saat serangan mengenai Raja, bidak penyerang dihapus dan nyawa menjadi 1; setelah itu aturan skak berlaku normal.',
    ),
    CustomPower(
      id: CustomPowerId.omniQueen,
      name: 'Omni Queen',
      shortDescription: 'Semua ratu putih bergerak seperti kuda',
      description:
          'Semua ratu putih mendapat langkah tambahan dengan pola kuda standar (1×2 atau 2×1). Ratu hitam tetap bergerak dengan aturan standar.',
    ),
    CustomPower(
      id: CustomPowerId.greyBishop,
      name: 'Grey Bishop',
      shortDescription: 'Semua gajah dapat bergeser ke samping',
      description:
          'Semua gajah putih dapat bergeser satu petak ke kiri atau kanan, lalu meluncur diagonal dari posisi geser tersebut. Gajah hitam tetap bergerak dengan aturan standar.',
    ),
  ];

  static List<CustomPower> deal({Random? random}) {
    final choices = [...all]..shuffle(random ?? Random());
    return choices;
  }

  static CustomPower byId(CustomPowerId id) =>
      all.firstWhere((power) => power.id == id);
}
