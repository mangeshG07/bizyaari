import 'dart:io';

import 'package:businessbuddy/utils/exported_path.dart';

class AddWithAi extends StatefulWidget {
  const AddWithAi({super.key});

  @override
  State<AddWithAi> createState() => _AddWithAiState();
}

class _AddWithAiState extends State<AddWithAi> {
  final _formKey = GlobalKey<FormState>();
  final controller = getIt<LBOController>();
  late final AiImageService aiImageService;

  @override
  void initState() {
    super.initState();
    controller.titleController.clear();
    controller.aiAboutCtrl.clear();
    controller.generatedImageBytes = null;
    aiImageService = AiImageService();

    _getUserNumber();
  }

  void _getUserNumber() async {
    controller.aiNumberCtrl.text =
        await LocalStorage.getString('mobile_no') ?? '';
    if (controller.businessList.isEmpty) {
      return null;
    }

    final index = controller.selectedBusiness.value;

    if (index! < 0 || index >= controller.businessList.length) {
      return null;
    }

    final business = controller.businessList[index];
    controller.aiAddressCtrl.text = business['address'] ?? '';
  }

  // @override
  // void dispose() {
  //   controller.titleController.dispose();
  //   controller.aiNumberCtrl.dispose();
  //   controller.aiAboutCtrl.dispose();
  //
  //   super.dispose();
  // }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppbarPlain(title: "Generate AI Image"),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16.w),
        child: Form(
          key: _formKey,
          child: Column(
            spacing: 12.h,
            children: [
              _buildBusinessDetails(),
              _buildTitle(context),
              _buildNumber(),
              _buildAddress(),
              _buildAbout(),

              _buildGenerateButton(),
              if (controller.isGenerating.value) _buildGeneratingStatus(),

              if (controller.generatedImageBytes != null)
                _buildGeneratedImage(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBusinessDetails() {
    return Obx(() {
      if (controller.businessList.isEmpty) {
        return const SizedBox.shrink();
      }

      final index = controller.selectedBusiness.value;

      if (index! < 0 || index >= controller.businessList.length) {
        return const SizedBox.shrink();
      }

      final business = controller.businessList[index];

      final name = (business['name'] ?? '').toString();
      final category = (business['category'] ?? '').toString();
      final image = (business['image'] ?? '').toString();

      return Container(
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: lightGrey),
        ),
        child: Column(
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10.r),
                  child: Image.network(
                    image,
                    width: 65.w,
                    height: 65.w,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) {
                      return Image.asset(
                        Images.defaultImage,
                        width: 65.w,
                        height: 65.w,
                        fit: BoxFit.cover,
                      );
                    },
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CustomText(
                        title: name,
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w700,
                        color: primaryBlack,
                      ),
                      SizedBox(height: 5.h),
                      CustomText(
                        title: category,
                        fontSize: 13.sp,
                        color: textGrey,
                      ),
                      SizedBox(height: 5.h),
                      CustomText(
                        title: 'Selected Business',
                        fontSize: 11.sp,
                        color: primaryColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ],
                  ),
                ),
                Icon(Icons.check_circle, color: primaryColor, size: 22.sp),
              ],
            ),
          ],
        ),
      );
    });
  }

  Widget _buildTitle(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTitleLabel('Post / Offer Title', isRequired: true),
        buildTextField(
          fillColor: Theme.of(context).scaffoldBackgroundColor,
          controller: controller.titleController,
          hintText: 'e.g. Happy Dhanteras, Vasubaras Celebration.',
          validator: (value) =>
              value!.trim().isEmpty ? 'Please enter title' : null,
        ),
        const SizedBox(height: 4),
        _buildLabel('Primary headline on the generated image.'),
      ],
    );
  }

  Widget _buildNumber() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTitleLabel('Contact / Mobile Number (shown on image)'),
        buildTextField(
          fillColor: Theme.of(Get.context!).scaffoldBackgroundColor,
          controller: controller.aiNumberCtrl,
          hintText: 'Enter your mobile number',
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(10),
          ],
          validator: (value) {
            if (value == null || value.trim().isEmpty) return null;
            if (!RegExp(r'^[6-9]\d{9}$').hasMatch(value)) {
              return 'Enter a valid mobile number';
            }
            return null;
          },
        ),
        const SizedBox(height: 4),
        _buildLabel(
          'Editable - Modify or leave blank if you dont want a number on the image.',
        ),
      ],
    );
  }

  Widget _buildAddress() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTitleLabel('Business Address', isRequired: true),

        buildTextField(
          maxLines: 4,
          minLines: 1,
          fillColor: Theme.of(Get.context!).scaffoldBackgroundColor,
          controller: controller.aiAddressCtrl,
          hintText: 'Enter your Business Address.',
          validator: (value) => value!.trim().isEmpty
              ? 'Please enter your business address'
              : null,
        ),
        const SizedBox(height: 4),
        _buildLabel(
          'Used as visual reference & context for AI, Sentences will not pasted as raw text onto the image.',
        ),
      ],
    );
  }

  Widget _buildAbout() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTitleLabel('Post Description & Details', isRequired: true),

        buildTextField(
          maxLines: 3,
          fillColor: Theme.of(Get.context!).scaffoldBackgroundColor,
          controller: controller.aiAboutCtrl,
          hintText:
              'Describe your offer,festival greeting, terms, or highlights.',
          validator: (value) =>
              value!.trim().isEmpty ? 'Please enter about' : null,
        ),
        const SizedBox(height: 4),
        _buildLabel(
          'Used as visual reference & context for AI, Sentences will not pasted as raw text onto the image.',
        ),
      ],
    );
  }

  // ============================================================
  // GENERATE BUTTON
  // ============================================================

  Widget _buildGenerateButton() {
    return Obx(
      () => GestureDetector(
        onTap: controller.isGenerating.value ? null : _generateImage,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: double.infinity,
          padding: EdgeInsets.symmetric(vertical: 16.h),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [primaryColor, primaryColor.withValues(alpha: 0.75)],
            ),
            borderRadius: BorderRadius.circular(14.r),
            boxShadow: [
              BoxShadow(
                color: primaryColor.withValues(alpha: 0.22),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                controller.isGenerating.value
                    ? Icons.hourglass_top_rounded
                    : Icons.auto_awesome,
                color: Colors.white,
                size: 21.sp,
              ),
              SizedBox(width: 9.w),
              CustomText(
                title: controller.isGenerating.value
                    ? 'Creating Your Image...'
                    : 'Generate AI Image',
                fontSize: 16.sp,
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Widget _buildGenerateButton() {
  //   return GestureDetector(
  //     onTap: controller.isGenerating.isTrue ? null : _generateImage,
  //
  //     child: Container(
  //       width: double.infinity,
  //
  //       padding: EdgeInsets.symmetric(vertical: 15.h),
  //
  //       decoration: BoxDecoration(
  //         color: controller.isGenerating.isTrue
  //             ? primaryColor.withValues(alpha: 0.6)
  //             : primaryColor,
  //
  //         borderRadius: BorderRadius.circular(12.r),
  //       ),
  //
  //       alignment: Alignment.center,
  //
  //       child: Row(
  //         mainAxisAlignment: MainAxisAlignment.center,
  //
  //         children: [
  //           Icon(Icons.auto_awesome, color: Colors.white, size: 20.sp),
  //
  //           SizedBox(width: 8.w),
  //
  //           CustomText(
  //             title: controller.isGenerating.isTrue
  //                 ? 'Generating...'
  //                 : 'Generate Image',
  //
  //             fontSize: 16.sp,
  //             color: Colors.white,
  //             fontWeight: FontWeight.w600,
  //           ),
  //         ],
  //       ),
  //     ),
  //   );
  // }

  // ============================================================
  // GENERATING STATUS
  // ============================================================

  Widget _buildGeneratingStatus() {
    return Container(
      padding: EdgeInsets.all(14.w),

      decoration: BoxDecoration(
        color: primaryColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12.r),
      ),

      child: Row(
        children: [
          const CircularProgressIndicator(strokeWidth: 2.5),

          SizedBox(width: 14.w),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                CustomText(
                  title: 'Creating your promotional image',
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w600,
                  color: primaryBlack,
                ),

                SizedBox(height: 5.h),

                CustomText(
                  title: controller.generationStatus.value,
                  fontSize: 12.sp,
                  color: textGrey,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // GENERATE IMAGE API
  // ============================================================

  Future<void> _generateImage() async {
    if (controller.isGenerating.value) return;
    removeFocus();
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final index = controller.selectedBusiness.value;

    if (index == null || index < 0 || index >= controller.businessList.length) {
      _showMessage('Please select a business first.');
      return;
    }

    final business = controller.businessList[index];

    final businessName = (business['name'] ?? '').toString().trim();
    final businessImage = (business['image'] ?? '').toString().trim();

    if (businessName.isEmpty) {
      _showMessage('Business name is missing.');
      return;
    }

    setState(() {
      controller.isGenerating.value = true;
      controller.generatedImageBytes = null;
      controller.generatedPrompt.value = '';
      controller.generationStatus.value =
          'Understanding your business details...';
    });

    try {
      // STEP 1 + STEP 2

      final result = await aiImageService.generatePromotionalImage(
        businessName: businessName,
        categoryName: business['category']?.toString() ?? '',
        businessAbout: controller.aiAboutCtrl.text.trim(),
        title: controller.titleController.text.trim(),
        description: controller.aiAboutCtrl.text.trim(),
        contactNumber: controller.aiNumberCtrl.text.trim().isEmpty
            ? null
            : controller.aiNumberCtrl.text.trim(),
        businessAddress: controller.aiAddressCtrl.text.trim(),
        businessLogoUrl: businessImage,
      );

      // final result = await aiImageService.generatePromotionalImage(
      //   businessImage: businessImage,
      //   businessName: businessName,
      //   businessAddress: controller.aiAddressCtrl.text.trim(),
      //   businessCategory: business['category']?.toString(),
      //
      //   title: controller.titleController.text.trim(),
      //
      //   mobileNumber: controller.aiNumberCtrl.text.trim().isEmpty
      //       ? null
      //       : controller.aiNumberCtrl.text.trim(),
      //
      //   description: controller.aiAboutCtrl.text.trim(),
      // );

      if (!mounted) return;

      setState(() {
        controller.generatedPrompt.value = result.generatedPrompt;
        controller.generatedImageBytes = result.imageBytes;
        controller.generationStatus.value = 'Image generated successfully!';
      });

      _showMessage('Promotional image generated successfully!');
    } catch (e, stacktrace) {
      if (!mounted) return;
      // print('errrrrrrrrrrrrrrrrrrrrrrrrror============?$e');
      // print('stacktrace============?$stacktrace');
      _showMessage(e.toString().replaceFirst('Exception: ', ''));
      controller.isGenerating.value = false;
    } finally {
      if (mounted) {
        controller.isGenerating.value = false;
      }
    }
  }

  // ============================================================
  // GENERATED IMAGE PREVIEW
  // ============================================================

  Widget _buildGeneratedImage() {
    return Container(
      padding: EdgeInsets.all(12.w),

      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: lightGrey),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          CustomText(
            title: 'Generated Image',
            fontSize: 17.sp,
            fontWeight: FontWeight.w700,
            color: primaryBlack,
          ),

          SizedBox(height: 12.h),

          ClipRRect(
            borderRadius: BorderRadius.circular(14.r),
            child: Image.memory(
              controller.generatedImageBytes!,
              width: double.infinity,
              fit: BoxFit.contain,
              gaplessPlayback: true,
            ),
          ),

          SizedBox(height: 15.h),

          // Row(
          //   children: [
          //     Expanded(
          //       child: OutlinedButton.icon(
          //         onPressed: isSaving ? null : _saveImage,
          //
          //         icon: const Icon(Icons.download),
          //
          //         label: const Text('Save'),
          //       ),
          //     ),
          //
          //     SizedBox(width: 10.w),
          //
          //     Expanded(
          //       child: ElevatedButton.icon(
          //         onPressed: _shareImage,
          //
          //         icon: const Icon(Icons.share),
          //
          //         label: const Text('Share'),
          //       ),
          //     ),
          //   ],
          // ),
          // ExpansionTile(
          //   tilePadding: EdgeInsets.zero,
          //
          //   title: CustomText(
          //     title: 'View Generated AI Prompt',
          //     fontSize: 14.sp,
          //     fontWeight: FontWeight.w600,
          //   ),
          //
          //   children: [
          //     SelectableText(
          //       controller.generatedPrompt.value,
          //
          //       style: TextStyle(fontSize: 13.sp, color: textGrey, height: 1.5),
          //     ),
          //   ],
          // ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: () {
                  if (controller.generatedImageBytes == null) return;

                  // Convert generated image bytes into a File
                  final file = File(
                    '${Directory.systemTemp.path}/businessbuddy_post_${DateTime.now().millisecondsSinceEpoch}.png',
                  );

                  file.writeAsBytesSync(controller.generatedImageBytes!);
                  //
                  // // Set image in existing controller
                  // controller.postImage.value = file;
                  // controller.postVideo.value = null;
                  // controller.postAbout.text = aboutCtrl.text.trim();

                  // Navigate to AddPost
                  Get.toNamed(
                    Routes.addPost,
                    arguments: {
                      'preserveData': true,
                      'image': file,
                      'description': controller.aiAboutCtrl.text.trim(),
                    },
                  );
                },
                child: Container(
                  padding: EdgeInsets.all(8.w),
                  decoration: BoxDecoration(
                    color: primaryColor,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  alignment: Alignment.center,
                  child: CustomText(
                    title: 'Share as Post',
                    fontSize: 14.sp,
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () {
                  if (controller.generatedImageBytes == null) return;

                  // Convert generated image bytes into a File
                  final file = File(
                    '${Directory.systemTemp.path}/businessbuddy_offer_${DateTime.now().millisecondsSinceEpoch}.png',
                  );

                  file.writeAsBytesSync(controller.generatedImageBytes!);
                  Get.toNamed(
                    Routes.addOffer,
                    arguments: {
                      'preserveData': true,
                      'image': file,
                      'description': controller.aiAboutCtrl.text.trim(),
                      'title': controller.titleController.text.trim(),
                    },
                  );
                },
                child: Container(
                  padding: EdgeInsets.all(8.w),
                  decoration: BoxDecoration(
                    color: primaryColor,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  alignment: Alignment.center,
                  child: CustomText(
                    title: 'Share as Offer',
                    fontSize: 14.sp,
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              GestureDetector(
                onTap: _generateImage,
                child: Container(
                  padding: EdgeInsets.all(8.w),
                  decoration: BoxDecoration(
                    color: primaryColor,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  alignment: Alignment.center,
                  child: CustomText(
                    title: 'Regenerate',
                    fontSize: 14.sp,
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // // ============================================================
  // // SAVE IMAGE TO GALLERY
  // // ============================================================
  //
  // Future<void> _saveImage() async {
  //   if ( controller.generatedImageBytes == null ||  controller.isSaving) return;
  //
  //   setState(() {
  //     isSaving = true;
  //   });
  //
  //   try {
  //     final hasAccess = await Gal.hasAccess();
  //
  //     if (!hasAccess) {
  //       final granted = await Gal.requestAccess();
  //
  //       if (!granted) {
  //         throw Exception('Gallery permission denied.');
  //       }
  //     }
  //
  //     await Gal.putImageBytes(
  //       generatedImageBytes!,
  //       name: 'BusinessBuddy_${DateTime.now().millisecondsSinceEpoch}',
  //     );
  //
  //     if (!mounted) return;
  //
  //     _showMessage('Image saved to gallery successfully!');
  //   } catch (e) {
  //     if (!mounted) return;
  //
  //     _showMessage(e.toString().replaceFirst('Exception: ', ''));
  //   } finally {
  //     if (mounted) {
  //       setState(() {
  //         isSaving = false;
  //       });
  //     }
  //   }
  // }

  // // ============================================================
  // // SHARE IMAGE
  // // ============================================================
  //
  // Future<void> _shareImage() async {
  //   if (generatedImageBytes == null) return;
  //
  //   try {
  //     final file = XFile.fromData(
  //       generatedImageBytes!,
  //       mimeType: 'image/png',
  //       name: 'businessbuddy_promotion.png',
  //     );
  //
  //     await Share.shareXFiles([file], text: 'Created with BusinessBuddy AI');
  //   } catch (e) {
  //     if (!mounted) return;
  //
  //     _showMessage('Unable to share image.');
  //   }
  // }

  // ============================================================
  // HELPERS
  // ============================================================

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Widget _buildTitleLabel(String title, {bool isRequired = false}) {
    return Padding(
      padding: EdgeInsets.only(left: 3.w, bottom: 8.h),
      child: buildLabel(title, isRequired: isRequired),
    );
  }

  Widget _buildLabel(String label) {
    return Padding(
      padding: EdgeInsets.only(left: 3.w, top: 5.h),
      child: CustomText(
        title: label,
        fontSize: 11.sp,
        maxLines: 3,
        textAlign: TextAlign.start,
        color: Colors.grey.shade500,
      ),
    );
  }
}
