import 'package:flutter/material.dart';
import 'dart:math';
import '../models/custom_power.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class DraftScreen extends StatefulWidget {
  final VoidCallback onBack;
  final ValueChanged<int> onRevealPower;
  final bool adminMode;
  final List<CustomPower> powers;

  const DraftScreen({
    super.key,
    required this.onBack,
    required this.onRevealPower,
    this.adminMode = false,
    this.powers = const [],
  });

  @override
  State<DraftScreen> createState() => _DraftScreenState();
}

class _DraftScreenState extends State<DraftScreen> {
  late int selectedCard = Random().nextInt(widget.adminMode ? 6 : 3) + 1;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppHeader(title: 'Draft Kekuatan', onBack: widget.onBack),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            children: [
              Center(
                child: Text(
                  widget.adminMode
                      ? 'PILIH KEKUATAN'
                      : 'PILIH 1 KARTU KEKUATAN',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.inkDark,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Center(
                child: Text(
                  widget.adminMode
                      ? 'Mode admin: semua kekuatan terlihat dan bisa dipilih.'
                      : 'Pilih satu kartu misteri. Kekuatan akan aktif selama pertandingan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    color: AppColors.muted,
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Users get three mystery offers; admins can choose from all six.
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: widget.adminMode ? 2 : 3,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: widget.adminMode ? 1.25 : 0.82,
                ),
                itemCount: widget.adminMode ? 6 : 3,
                itemBuilder: (context, index) {
                  final cardNum = index + 1;
                  final isSelected = selectedCard == cardNum;

                  return GestureDetector(
                    onTap: () => setState(() => selectedCard = cardNum),
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.cardBg,
                        border: Border.all(
                          color: isSelected ? AppColors.gold : AppColors.line,
                          width: isSelected ? 2.5 : 1.2,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (!widget.adminMode) ...[
                            Text(
                              '?',
                              style: TextStyle(
                                fontSize: 34,
                                fontWeight: FontWeight.w900,
                                color:
                                    isSelected
                                        ? AppColors.gold
                                        : AppColors.muted,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'KARTU $cardNum',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.inkDark,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ] else ...[
                            Text(
                              widget.powers[index].name,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: AppColors.inkDark,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              child: Text(
                                widget.powers[index].shortDescription,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AppColors.muted,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 20),
              Center(
                child: Text(
                  widget.adminMode
                      ? '${widget.powers[selectedCard - 1].name} dipilih'
                      : 'Kartu $selectedCard dipilih',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkDark,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              PrimaryButton(
                label: 'UNGKAP KEKUATAN',
                onPressed: () => widget.onRevealPower(selectedCard),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ],
    );
  }
}
