import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:maheksync/app/models/youth_model.dart';
import 'package:maheksync/app/utils/app_colors.dart';
import 'package:maheksync/app/utils/font_family.dart';
import 'package:maheksync/app/widgets/global_widgets.dart';
import 'package:maheksync/app/widgets/text_field_widget.dart';
import 'package:maheksync/app/widgets/text_widget.dart';
import 'package:maheksync/app/constant/round_shape_button.dart';
import 'package:maheksync/app/modules/youth_management/controllers/youth_management_controller.dart';
import 'package:maheksync/app/modules/youth_management/widgets/youth_address_dialog.dart';

class YouthFormDialog extends StatefulWidget {
  final YouthManagementController controller;
  final YouthModel? youth;
  final bool isDark;

  const YouthFormDialog({
    super.key,
    required this.controller,
    required this.isDark,
    this.youth,
  });

  @override
  State<YouthFormDialog> createState() => _YouthFormDialogState();
}

class _YouthFormDialogState extends State<YouthFormDialog> {
  static const String _manageAddressesValue = '__manage_addresses__';

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _mobileController;
  DateTime? _birthDate;
  String _address = '';
  String _status = YouthStatus.regular;
  String? _dateError;
  bool _saving = false;

  bool get _isEdit => widget.youth != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.youth?.name ?? '');
    _mobileController =
        TextEditingController(text: widget.youth?.mobileNumber ?? '');
    _address = widget.youth?.address?.trim() ?? '';
    _birthDate = widget.youth?.birthDate;
    _status = YouthStatus.label(widget.youth?.status);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _mobileController.dispose();
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    DateTime temp = _birthDate ?? DateTime(now.year - 20, now.month, now.day);
    if (temp.isAfter(now)) temp = DateTime(now.year - 20, now.month, now.day);

    final dark = widget.isDark;
    final picked = await showDialog<DateTime>(
      context: context,
      barrierColor:
          dark ? Colors.black.withValues(alpha: 0.6) : Colors.black26,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(20),
          child: Container(
            width: 440,
            decoration: BoxDecoration(
              color: dark
                  ? AppThemeData.surfaceElevated
                  : AppThemeData.primaryWhite,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: dark ? AppThemeData.surfaceBorder : AppThemeData.grey3,
                width: 0.6,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppThemeData.primaryBlack
                      .withValues(alpha: dark ? 0.4 : 0.12),
                  blurRadius: 30,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: TextCustom(
                        title: 'Cancel',
                        fontSize: 14,
                        fontFamily: FontFamily.medium,
                        color: AppThemeData.grey6,
                      ),
                    ),
                    TextCustom(
                      title: 'Select Birthdate',
                      fontSize: 14,
                      fontFamily: FontFamily.semiBold,
                      color:
                          dark ? AppThemeData.primaryWhite : AppThemeData.grey10,
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, temp),
                      child: TextCustom(
                        title: 'Confirm',
                        fontSize: 14,
                        fontFamily: FontFamily.semiBold,
                        color: AppThemeData.primary50,
                      ),
                    ),
                  ],
                ),
                spaceH(height: 8),
                Container(
                  height: 230,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: dark ? AppThemeData.grey9 : AppThemeData.grey1,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: dark ? AppThemeData.grey8 : AppThemeData.grey3,
                      width: 0.6,
                    ),
                  ),
                  child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.date,
                    initialDateTime: temp,
                    maximumDate: now,
                    dateOrder: DatePickerDateOrder.dmy,
                    onDateTimeChanged: (value) => temp = value,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        _birthDate = picked;
        _dateError = null;
      });
    }
  }

  Future<void> _save() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    if (_birthDate == null) {
      setState(() => _dateError = 'Birthdate is required');
      return;
    }
    if (_birthDate!.isAfter(DateTime.now())) {
      setState(() => _dateError = 'Birthdate cannot be in the future');
      return;
    }

    setState(() => _saving = true);
    bool ok;
    if (_isEdit) {
      ok = await widget.controller.updateYouth(
        widget.youth!,
        name: _nameController.text,
        mobileNumber: _mobileController.text.trim(),
        address: _address,
        birthDate: _birthDate!,
        status: _status,
      );
    } else {
      ok = await widget.controller.addYouth(
        name: _nameController.text,
        mobileNumber: _mobileController.text.trim(),
        address: _address,
        birthDate: _birthDate!,
        status: _status,
      );
    }
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final width = MediaQuery.of(context).size.width;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: Container(
        width: width >= 520 ? 460 : width * 0.92,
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
                      color: AppThemeData.primary50.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      _isEdit ? Icons.edit_rounded : Icons.person_add_rounded,
                      size: 20,
                      color: AppThemeData.primary50,
                    ),
                  ),
                  spaceW(width: 12),
                  Expanded(
                    child: TextCustom(
                      title: _isEdit ? 'Edit Yuvan' : 'Add Yuvan',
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
              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFieldWidget(
                      title: 'YUVAN NAME',
                      hintText: 'Enter yuvan name',
                      controller: _nameController,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Yuvan name is required';
                        }
                        return null;
                      },
                    ),
                    spaceH(height: 16),
                    TextFieldWidget(
                      title: 'MOBILE NUMBER',
                      hintText: 'Enter 10 digit mobile number',
                      controller: _mobileController,
                      textInputType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],
                      validator: (value) {
                        final v = (value ?? '').trim();
                        if (v.isEmpty) return 'Mobile number is required';
                        if (v.length != 10) return 'Enter 10 digit number';
                        return null;
                      },
                    ),
                    spaceH(height: 16),
                    TextCustom(
                      title: 'BIRTHDATE',
                      fontSize: 11,
                      fontFamily: FontFamily.medium,
                      color: isDark ? AppThemeData.grey5 : AppThemeData.grey6,
                    ),
                    spaceH(height: 8),
                    GestureDetector(
                      onTap: _saving ? null : _pickBirthDate,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 15),
                        decoration: BoxDecoration(
                          color: isDark ? AppThemeData.grey9 : AppThemeData.grey1,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: _dateError != null
                                ? AppThemeData.danger300
                                : (isDark
                                    ? AppThemeData.grey8
                                    : AppThemeData.grey3),
                            width: _dateError != null ? 1.2 : 0.8,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.calendar_today_rounded,
                              size: 17,
                              color: _birthDate != null
                                  ? AppThemeData.primary50
                                  : AppThemeData.grey6,
                            ),
                            spaceW(width: 10),
                            Expanded(
                              child: TextCustom(
                                title: _birthDate != null
                                    ? DateFormat('dd/MM/yyyy').format(_birthDate!)
                                    : 'Select birthdate',
                                fontSize: 14,
                                fontFamily: _birthDate != null
                                    ? FontFamily.medium
                                    : FontFamily.regular,
                                color: _birthDate != null
                                    ? (isDark
                                        ? AppThemeData.primaryWhite
                                        : AppThemeData.grey10)
                                    : AppThemeData.grey6,
                              ),
                            ),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 18,
                              color: AppThemeData.grey6,
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_dateError != null) ...[
                      spaceH(height: 6),
                      TextCustom(
                        title: _dateError!,
                        fontSize: 12,
                        fontFamily: FontFamily.medium,
                        color: AppThemeData.danger400,
                      ),
                    ],
                    spaceH(height: 16),
                    TextCustom(
                      title: 'ADDRESS',
                      fontSize: 11,
                      fontFamily: FontFamily.medium,
                      color: isDark ? AppThemeData.grey5 : AppThemeData.grey6,
                    ),
                    spaceH(height: 8),
                    _buildAddressDropdown(isDark),
                    spaceH(height: 16),
                    TextCustom(
                      title: 'STATUS',
                      fontSize: 11,
                      fontFamily: FontFamily.medium,
                      color: isDark ? AppThemeData.grey5 : AppThemeData.grey6,
                    ),
                    spaceH(height: 8),
                    _buildStatusDropdown(isDark),
                  ],
                ),
              ),
              spaceH(height: 24),
              Row(
                children: [
                  Expanded(
                    child: RoundShapeButton(
                      title: 'Cancel',
                      buttonColor: Colors.transparent,
                      buttonTextColor: isDark
                          ? AppThemeData.grey3
                          : AppThemeData.grey7,
                      borderColor: isDark
                          ? AppThemeData.grey7
                          : AppThemeData.grey4,
                      borderRadius: 12,
                      height: 48,
                      textSize: 14,
                      onTap: () => Navigator.pop(context),
                    ),
                  ),
                  spaceW(width: 12),
                  Expanded(
                    child: RoundShapeButton(
                      title: _saving ? 'Saving...' : 'Save',
                      buttonColor: AppThemeData.primary50,
                      buttonTextColor: AppThemeData.primaryWhite,
                      borderColor: Colors.transparent,
                      borderRadius: 12,
                      height: 48,
                      textSize: 14,
                      onTap: _saving ? () {} : _save,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openManageAddresses() {
    showDialog(
      context: context,
      barrierColor: widget.isDark
          ? Colors.black.withValues(alpha: 0.6)
          : Colors.black26,
      builder: (_) => YouthAddressDialog(
        controller: widget.controller,
        isDark: widget.isDark,
      ),
    );
  }

  Widget _buildAddressDropdown(bool isDark) {
    // Managed addresses + any in-use values; keep the current value
    // selectable even when it is missing from the loaded options.
    final visibleOptions = [...widget.controller.allAddressOptions];
    if (_address.isNotEmpty && !visibleOptions.contains(_address)) {
      visibleOptions.insert(0, _address);
    }

    Widget optionRow(IconData icon, String label, Color color) {
      return Row(
        children: [
          Icon(icon, size: 16, color: color),
          spaceW(width: 8),
          Expanded(
            child: TextCustom(
              title: label,
              fontSize: 14,
              fontFamily: FontFamily.medium,
              color: isDark ? AppThemeData.grey1 : AppThemeData.grey10,
              maxLine: 1,
            ),
          ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: isDark ? AppThemeData.grey9 : AppThemeData.grey1,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? AppThemeData.grey8 : AppThemeData.grey3,
          width: 0.8,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _address,
          isExpanded: true,
          dropdownColor:
              isDark ? AppThemeData.surfaceElevated : AppThemeData.primaryWhite,
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: AppThemeData.primary50,
            size: 20,
          ),
          style: TextStyle(
            fontFamily: FontFamily.medium,
            fontSize: 14,
            color: isDark ? AppThemeData.grey1 : AppThemeData.grey10,
          ),
          items: [
            DropdownMenuItem<String>(
              value: '',
              child: TextCustom(
                title: 'Select Address',
                fontSize: 14,
                fontFamily: FontFamily.medium,
                color: isDark ? AppThemeData.grey5 : AppThemeData.grey6,
              ),
            ),
            for (final address in visibleOptions)
              DropdownMenuItem<String>(
                value: address,
                child: optionRow(
                  Icons.location_on_outlined,
                  address,
                  AppThemeData.neonOrange,
                ),
              ),
            DropdownMenuItem<String>(
              value: _manageAddressesValue,
              child: Row(
                children: [
                  Icon(
                    Icons.add_circle_outline_rounded,
                    size: 16,
                    color: AppThemeData.primary50,
                  ),
                  spaceW(width: 8),
                  Expanded(
                    child: TextCustom(
                      title: 'Manage Addresses',
                      fontSize: 14,
                      fontFamily: FontFamily.bold,
                      color: AppThemeData.primary50,
                      maxLine: 1,
                    ),
                  ),
                ],
              ),
            ),
          ],
          onChanged: (value) {
            if (value == null) return;
            if (value == _manageAddressesValue) {
              // Keep the current selection - just open the manager.
              _openManageAddresses();
              return;
            }
            setState(() => _address = value);
          },
        ),
      ),
    );
  }

  Widget _buildStatusDropdown(bool isDark) {
    // Defaults + user-created statuses; keep the current value selectable
    // even if its status is missing from the loaded options.
    final options = widget.controller.allStatusOptions;
    final visibleOptions = [...options];
    if (!visibleOptions.contains(_status)) {
      visibleOptions.insert(0, _status);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: isDark ? AppThemeData.grey9 : AppThemeData.grey1,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? AppThemeData.grey8 : AppThemeData.grey3,
          width: 0.8,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _status,
          isExpanded: true,
          dropdownColor:
              isDark ? AppThemeData.surfaceElevated : AppThemeData.primaryWhite,
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: AppThemeData.primary50,
            size: 20,
          ),
          style: TextStyle(
            fontFamily: FontFamily.medium,
            fontSize: 14,
            color: isDark ? AppThemeData.grey1 : AppThemeData.grey10,
          ),
          items: visibleOptions.map((status) {
            final color = YouthStatus.colorOf(status);
            return DropdownMenuItem<String>(
              value: status,
              child: Row(
                children: [
                  Icon(YouthStatus.iconOf(status), size: 16, color: color),
                  spaceW(width: 8),
                  TextCustom(
                    title: status,
                    fontSize: 14,
                    fontFamily: FontFamily.medium,
                    color: isDark ? AppThemeData.grey1 : AppThemeData.grey10,
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: (value) {
            if (value == null) return;
            setState(() => _status = value);
          },
        ),
      ),
    );
  }
}
