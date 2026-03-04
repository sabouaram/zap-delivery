import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../providers/restaurant_provider.dart';
import '../utils/app_colors.dart';
import '../utils/validation_utils.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_text_field.dart';
import 'connectivity_banner.dart';

class AddMenuItemScreen extends StatefulWidget {
  final int restaurantId;
  final int categoryId;

  const AddMenuItemScreen(
      {super.key, required this.restaurantId, required this.categoryId});

  @override
  State<AddMenuItemScreen> createState() => _AddMenuItemScreenState();
}

class _AddMenuItemScreenState extends State<AddMenuItemScreen>
    with ConnectivityMixin<AddMenuItemScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  File? _imageFile;
  bool _isAvailable = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => startHealthCheck());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    stopHealthCheck();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85);

    if (image != null) {
      final file = File(image.path);
      final fileSize = await file.length();
      final sizeError = ValidationUtils.validateImageSize(fileSize);
      if (sizeError != null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text(sizeError, style: GoogleFonts.inter()),
                backgroundColor: AppColors.error),
          );
        }
        return;
      }
      setState(() => _imageFile = file);
    }
  }

  Future<void> _createMenuItem() async {
    if (!_formKey.currentState!.validate()) return;
    if (_imageFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Please select an image', style: GoogleFonts.inter()),
            backgroundColor: AppColors.error),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final provider = Provider.of<RestaurantProvider>(context, listen: false);
      final success = await provider.createMenuItem(
        restaurantId: widget.restaurantId,
        categoryId: widget.categoryId,
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        price: double.parse(_priceController.text.trim()),
        isAvailable: _isAvailable,
        imageFile: _imageFile!,
      );

      if (!mounted) return;

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text('Item added successfully', style: GoogleFonts.inter()),
              backgroundColor: AppColors.success),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(friendlyError(provider.errorMessage),
                  style: GoogleFonts.inter()),
              backgroundColor: AppColors.error),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(friendlyError(e), style: GoogleFonts.inter()),
              backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
          backgroundColor: AppColors.primary,
          title: Text('Add Menu Item',
              style: GoogleFonts.inter(
                  fontWeight: FontWeight.w600, color: Colors.white)),
          leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context))),
      body: wrapWithConnectivityBanner(
        SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GestureDetector(
                  onTap: _pickImage,
                  child: Container(
                    height: 200,
                    decoration: BoxDecoration(
                        color: AppColors.surfaceLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border)),
                    child: _imageFile != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.file(_imageFile!, fit: BoxFit.cover))
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.add_photo_alternate,
                                  size: 48, color: AppColors.textHint),
                              const SizedBox(height: 8),
                              Text('Tap to add image',
                                  style: GoogleFonts.inter(
                                      color: AppColors.textSecondary)),
                              Text('Max 5MB',
                                  style: GoogleFonts.inter(
                                      fontSize: 12, color: AppColors.textHint)),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 24),
                CustomTextField(
                    label: 'Item Name',
                    hint: 'Enter item name',
                    controller: _nameController,
                    prefixIcon: const Icon(Icons.fastfood),
                    maxLength: 35,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s]'))
                    ],
                    validator: ValidationUtils.validateMenuItemName),
                const SizedBox(height: 16),
                CustomTextField(
                    label: 'Description',
                    hint: 'Enter description',
                    controller: _descriptionController,
                    prefixIcon: const Icon(Icons.description),
                    maxLines: 3,
                    maxLength: 150,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s]'))
                    ],
                    validator: ValidationUtils.validateMenuItemDescription),
                const SizedBox(height: 16),
                CustomTextField(
                    label: 'Price',
                    hint: 'Enter price',
                    controller: _priceController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    prefixIcon: const Icon(Icons.attach_money),
                    validator: ValidationUtils.validatePrice),
                const SizedBox(height: 16),
                Row(children: [
                  Text('Available',
                      style: GoogleFonts.inter(
                          fontSize: 16, fontWeight: FontWeight.w500)),
                  const Spacer(),
                  Switch(
                      value: _isAvailable,
                      onChanged: (value) =>
                          setState(() => _isAvailable = value),
                      activeColor: AppColors.success)
                ]),
                const SizedBox(height: 32),
                CustomButton(
                    text: 'Add Item',
                    onPressed: _createMenuItem,
                    isLoading: _isLoading),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
