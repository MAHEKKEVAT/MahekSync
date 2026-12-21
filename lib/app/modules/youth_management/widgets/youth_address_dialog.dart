import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:maheksync/app/models/youth_model.dart';
import 'package:maheksync/app/utils/app_colors.dart';
import 'package:maheksync/app/utils/font_family.dart';
import 'package:maheksync/app/widgets/global_widgets.dart';
import 'package:maheksync/app/widgets/text_field_widget.dart';
import 'package:maheksync/app/widgets/text_widget.dart';
import 'package:maheksync/app/constant/round_shape_button.dart';
import 'package:maheksync/app/modules/youth_management/controllers/youth_management_controller.dart';

class YouthAddressDialog extends StatefulWidget {
  final YouthManagementController controller;
  final bool isDark;

  const YouthAddressDialog({
    super.key,
    required this.controller,
    required this.isDark,
  });

  @override
  State<YouthAddressDialog> createState() => _YouthAddressDialogState();
}

class _YouthAddressDialogState extends State<YouthAddressDialog> {
  final TextEditingController _nameController = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _addAddress() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Enter address name');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = await widget.controller.addAddress(name);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      _nameController.clear();
    }
  }

  Future<void> _deleteAddress(AddressModel address) async {
    setState(() => _busy = true);
    await widget.controller.deleteAddress(address);
    if (!mounted) return;
    setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final width = MediaQuery.of(context).size.width;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: Container(
        width: width >= 520 ? 470 : width * 0.94,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: isDark ? AppThemeData.surfaceElevated : AppThemeData.primaryWhite,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark ? AppThemeData.surfaceBorder : AppThemeData.grey3,
            width: 0.6,
          ),
          boxShadow: [
            BoxShadow(
              color: AppThemeData.primaryBlack.withValues(alpha: isDark ? 0.4 : 0.12),
              blurRadius: 30,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppThemeData.neonOrange.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      Icons.location_on_rounded,
                      size: 20,
                      color: AppThemeData.neonOrange,
                    ),
                  ),
                  spaceW(width: 12),
                  Expanded(
                    child: TextCustom(
                      title: 'Manage Addresses',
                      fontSize: 17,
                      fontFamily: FontFamily.bold,
                      color: isDark ? AppThemeData.primaryWhite : AppThemeData.grey10,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: isDark ? AppThemeData.grey9 : AppThemeData.grey2,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 17,
                        color: AppThemeData.grey6,
                      ),
                    ),
                  ),
                ],
              ),
              spaceH(height: 20),
              TextCustom(
                title: 'ADD ADDRESS',
                fontSize: 11,
                fontFamily: FontFamily.medium,
                color: isDark ? AppThemeData.grey5 : AppThemeData.grey6,
              ),
              spaceH(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFieldWidget(
                      title: '',
                      hintText: 'Enter address name (Gujarati OK)',
                      controller: _nameController,
                      enabled: !_busy,
                    ),
                  ),
                  spaceW(width: 10),
                  RoundShapeButton(
                    title: _busy ? 'Adding...' : 'Add',
                    buttonColor: AppThemeData.neonOrange,
                    buttonTextColor: AppThemeData.primaryWhite,
                    borderColor: Colors.transparent,
                    borderRadius: 12,
                    height: 48,
                    textSize: 14,
                    onTap: _busy ? () {} : _addAddress,
                  ),
                ],
              ),
              if (_error != null) ...[
                spaceH(height: 6),
                TextCustom(
                  title: _error!,
                  fontSize: 12,
                  fontFamily: FontFamily.medium,
                  color: AppThemeData.danger400,
                ),
              ],
              spaceH(height: 20),
              TextCustom(
                title: 'ALL ADDRESSES',
                fontSize: 11,
                fontFamily: FontFamily.medium,
                color: isDark ? AppThemeData.grey5 : AppThemeData.grey6,
              ),
              spaceH(height: 10),
              Obx(() {
                final addresses = widget.controller.addresses;
                if (addresses.isEmpty) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 22),
                    decoration: BoxDecoration(
                      color: isDark ? AppThemeData.grey9 : AppThemeData.grey1,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark ? AppThemeData.grey8 : AppThemeData.grey3,
                        width: 0.7,
                      ),
                    ),
                    child: TextCustom(
                      title: 'No addresses yet — add one above',
                      fontSize: 13,
                      fontFamily: FontFamily.medium,
                      color: isDark ? AppThemeData.grey5 : AppThemeData.grey6,
                      textAlign: TextAlign.center,
                    ),
                  );
                }
                return ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 320),
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        for (final address in addresses)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _addressRow(isDark, address),
                          ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _addressRow(bool isDark, AddressModel address) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? AppThemeData.grey9 : AppThemeData.grey1,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: (isDark ? AppThemeData.grey8 : AppThemeData.grey3)
              .withValues(alpha: 0.8),
          width: 0.7,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.location_on_rounded,
            size: 16,
            color: AppThemeData.neonOrange,
          ),
          spaceW(width: 9),
          Expanded(
            child: TextCustom(
              title: address.name,
              fontSize: 14,
              fontFamily: FontFamily.medium,
              color: isDark ? AppThemeData.grey1 : AppThemeData.grey10,
              maxLine: 2,
            ),
          ),
          spaceW(width: 8),
          GestureDetector(
            onTap: _busy ? null : () => _deleteAddress(address),
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppThemeData.danger400.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AppThemeData.danger400.withValues(alpha: 0.35),
                  width: 0.7,
                ),
              ),
              child: Icon(
                Icons.delete_outline_rounded,
                size: 16,
                color: AppThemeData.danger400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
