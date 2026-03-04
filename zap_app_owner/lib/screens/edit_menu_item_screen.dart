import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/restaurant.dart';
import '../providers/restaurant_provider.dart';
import '../utils/app_colors.dart';
import '../utils/validation_utils.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_text_field.dart';
import 'connectivity_banner.dart';

class EditMenuItemScreen extends StatefulWidget {
  final MenuItem item;
  final int restaurantId;

  const EditMenuItemScreen(
      {super.key, required this.item, required this.restaurantId});

  @override
  State<EditMenuItemScreen> createState() => _EditMenuItemScreenState();
}

class _EditMenuItemScreenState extends State<EditMenuItemScreen>
    with ConnectivityMixin<EditMenuItemScreen> {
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
    _nameController.text = widget.item.name;
    _descriptionController.text = widget.item.description;
    _priceController.text = widget.item.price.toStringAsFixed(2);
    _isAvailable = widget.item.isAvailable;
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

  Future<void> _updateMenuItem() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final provider = Provider.of<RestaurantProvider>(context, listen: false);
      final success = await provider.updateMenuItem(
        restaurantId: widget.restaurantId,
        itemId: widget.item.id,
        name: _nameController.text.trim() != widget.item.name
            ? _nameController.text.trim()
            : null,
        description:
            _descriptionController.text.trim() != widget.item.description
                ? _descriptionController.text.trim()
                : null,
        price: double.parse(_priceController.text.trim()) != widget.item.price
            ? double.parse(_priceController.text.trim())
            : null,
        isAvailable:
            _isAvailable != widget.item.isAvailable ? _isAvailable : null,
        imageFile: _imageFile,
      );

      if (!mounted) return;

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text('Item updated successfully', style: GoogleFonts.inter()),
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
          title: Text('Edit Menu Item',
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
                        : (widget.item.imageUrl != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: CachedNetworkImage(
                                    imageUrl: widget.item.imageUrl!,
                                    fit: BoxFit.cover,
                                    key: ValueKey(widget.item.imageUrl),
                                    placeholder: (context, url) => const Center(
                                        child: CircularProgressIndicator()),
                                    errorWidget: (context, url, error) =>
                                        Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              const Icon(Icons.fastfood,
                                                  size: 48,
                                                  color: AppColors.textHint),
                                              const SizedBox(height: 8),
                                              Text('Tap to change image',
                                                  style: GoogleFonts.inter(
                                                      color: AppColors
                                                          .textSecondary))
                                            ])))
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
                                            fontSize: 12,
                                            color: AppColors.textHint)),
                                  ])),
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
                      activeThumbColor: AppColors.success)
                ]),
                const SizedBox(height: 32),
                CustomButton(
                    text: 'Update Item',
                    onPressed: _updateMenuItem,
                    isLoading: _isLoading),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
