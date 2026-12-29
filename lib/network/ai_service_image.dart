import 'package:dio/dio.dart';

import '../utils/exported_path.dart' hide MultipartFile, FormData;

// -----------------------------------------------------------------------------
// RESULT
// -----------------------------------------------------------------------------
class AiImageResult {
  final String generatedPrompt;
  final Uint8List imageBytes;

  const AiImageResult({
    required this.generatedPrompt,
    required this.imageBytes,
  });
}

// -----------------------------------------------------------------------------
// SERVICE
// -----------------------------------------------------------------------------

class AiImageService {
  late final Dio _dio;

  final AiImagePromptBuilder _promptBuilder = AiImagePromptBuilder();

  AiImageService._(this._dio);

  static Future<AiImageService> create() async {
    final apiKey = await LocalStorage.getString(apiSecretKey);

    if (apiKey == null || apiKey.trim().isEmpty) {
      throw Exception('OpenAI API key is missing.');
    }

    final dio = Dio(
      BaseOptions(
        baseUrl: OpenAIConfig.gptBaseUrl,
        connectTimeout: const Duration(seconds: 60),
        receiveTimeout: const Duration(seconds: 180),
        sendTimeout: const Duration(seconds: 30),
        headers: {
          'Authorization': 'Bearer ${apiKey.trim()}',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    return AiImageService._(dio);
  }

  //
  // AiImageService() {
  //
  //   await LocalStorage.getString(apiSecretKey);
  //
  //
  //   if (OpenAIConfig.apiSecretKey.isEmpty) {
  //     throw Exception('OpenAI API key is missing.');
  //   }
  //
  //   _dio = Dio(
  //     BaseOptions(
  //       baseUrl: OpenAIConfig.gptBaseUrl,
  //       connectTimeout: const Duration(seconds: 60),
  //       receiveTimeout: const Duration(seconds: 180),
  //       sendTimeout: const Duration(seconds: 30),
  //       headers: {
  //         'Authorization': 'Bearer ${OpenAIConfig.apiSecretKey}',
  //         'Content-Type': 'application/json',
  //         'Accept': 'application/json',
  //       },
  //     ),
  //   );
  // }

  // ============================================================
  // MAIN IMAGE GENERATION
  // ============================================================

  Future<AiImageResult> generatePromotionalImage({
    required String businessName,
    required String categoryName,
    required String title,
    required String description,
    String businessAbout = '',
    String? contactNumber,
    String? businessAddress,
    Uint8List? businessLogoBytes,
    String? businessLogoUrl,
    String watermark = 'Created with Bizyaari',
  }) async {
    // Step 1: Validate campaign input.
    _validateInput(
      businessName: businessName,
      title: title,
      description: description,
    );

    // Step 2: Resolve contact number.
    final normalizedContact = _normalizeContactNumber(contactNumber);

    // Step 3: Resolve business logo.
    // Logo download uses a separate Dio instance so that the
    // OpenAI Authorization header is never sent to the logo host.
    // Uint8List? logoBytes = businessLogoBytes;
    //
    // if ((logoBytes == null || logoBytes.isEmpty) &&
    //     businessLogoUrl != null &&
    //     businessLogoUrl.trim().isNotEmpty) {
    //   logoBytes = await _downloadBusinessImage(businessLogoUrl);
    // }

    // 1. Start logo download and prompt generation simultaneously.
    final Future<Uint8List?> logoFuture =
        businessLogoBytes != null && businessLogoBytes.isNotEmpty
        ? Future.value(businessLogoBytes)
        : _downloadBusinessImage(businessLogoUrl ?? '');

    // Step 4: Generate the final creative prompt.
    final generatedPrompt = await generateImagePrompt(
      businessName: businessName,
      categoryName: categoryName,
      businessAbout: businessAbout,
      title: title,
      description: description,
      contactNumber: normalizedContact,
      // businessImageBytes: logoBytes,
    );

    // print('generatedPrompt=============.$generatedPrompt');

    final logoBytes = await logoFuture;

    // Generate the poster from text. The original logo is overlaid separately.
    final generatedImageBytes = await generateImage(prompt: generatedPrompt);
    // print('generatedImageBytes=============.$generatedImageBytes');

    // Add the original logo patch, watermark, and address.
    final finalImageBytes = await AiImageComposer.compose(
      backgroundBytes: generatedImageBytes,
      businessLogoBytes: logoBytes,
      address: businessAddress ?? '',
      watermark: watermark,
    );

    // final sizeInKB = finalImageBytes.length / 1024;

    // debugPrint('Final Image Size: ${sizeInKB.toStringAsFixed(2)} KB');

    return AiImageResult(
      generatedPrompt: generatedPrompt,
      imageBytes: finalImageBytes,
    );
  }

  // ------------------------------------------------------------
  // PROMPT GENERATION
  // ------------------------------------------------------------

  Future<String> generateImagePrompt({
    required String businessName,
    required String categoryName,
    required String businessAbout,
    required String title,
    required String description,
    required String? contactNumber,
    // Uint8List? businessImageBytes,
  }) async {
    final detectedOffer = _promptBuilder.detectOfferInBrief(title, description);
    final extractedServices = _promptBuilder.extractServicesFromBrief(
      title,
      description,
    );
    final hasEnumeratedServices =
        extractedServices.length >= 2 ||
        _promptBuilder.hasEnumeratedServicesInBrief(title, description);
    final urgencyBadge = _promptBuilder.detectUrgencyBadgeText(
      title,
      description,
    );
    final disclaimerText = _promptBuilder.detectDisclaimerText(
      title,
      description,
    );
    final contactAction = _promptBuilder.getContactActionLabel(
      title,
      description,
      categoryName: categoryName,
      businessAbout: businessAbout,
      hasOffer: detectedOffer.hasOffer,
    );
    // // PHP chooses each creative direction once per generation. Reuse the same
    // // choices in both messages so they cannot contradict each other.
    // final ctaDirection = _promptBuilder.getRandomCtaDirection(contactAction);
    // final cardOfferDirection = _promptBuilder.getRandomCardOfferDirection(
    //   detectedOffer.secondary,
    // );
    // final servicePresentationMode = _promptBuilder
    //     .getRandomServicePresentationMode();
    // final brandHeaderDirection = _promptBuilder.getRandomBrandHeaderDirection(
    //   businessName,
    //   contactNumber,
    // );
    // final copyAngleDirection = _promptBuilder.getRandomCopyAngleDirection(
    //   categoryName,
    //   title,
    //   description,
    // );
    // final aestheticDirection = _promptBuilder.getRandomAestheticDirection(
    //   title,
    //   description,
    // );

    // 1. Get art directions from the prompt builder.
    final festivalDirection = _promptBuilder.getFestivalArtDirection(
      title,
      description,
    );

    final seasonalDirection = _promptBuilder.getSeasonalAndThemeArtDirection(
      title,
      description,
    );

    final keywordDirection = _promptBuilder.extractBriefKeywordDirection(
      title,
      description,
    );

    final promotionDirection = _promptBuilder.getPromotionArtDirection(
      title,
      description,
    );

    final serviceDirection = _promptBuilder.getServiceArtDirection(
      categoryName: categoryName,
      businessAbout: businessAbout,
      title: title,
      description: description,
    );

    final languageDirection = _promptBuilder.getCopyLanguageDirection(
      title,
      description,
    );

    // 2. THIS IS THE IMPORTANT PROMPT BUILDER CALL.
    final systemPrompt = _promptBuilder.buildSystemPrompt(
      businessName: businessName,
      categoryName: categoryName,
      title: title,
      description: description,
      contactNumber: contactNumber,
      contactAction: contactAction ?? '',
      festivalDirection: festivalDirection,
      seasonalDirection: seasonalDirection,
      keywordDirection: keywordDirection,
      promotionDirection: promotionDirection,
      serviceDirection: serviceDirection,
      languageDirection: languageDirection,
      businessAbout: businessAbout,
      primaryOffer: detectedOffer.primary,
      secondaryOffer: detectedOffer.secondary,
      urgencyBadge: urgencyBadge,
      disclaimerText: disclaimerText,
      extractedServices: extractedServices,
      hasEnumeratedServices: hasEnumeratedServices,
      // ctaDirection: ctaDirection,
      // cardOfferDirection: cardOfferDirection,
      // servicePresentationMode: servicePresentationMode,
      // brandHeaderDirection: brandHeaderDirection,
      // copyAngleDirection: copyAngleDirection,
      // aestheticDirection: aestheticDirection,
    );

    // 3. Build the user message.
    final userPrompt = _promptBuilder.buildUserPrompt(
      businessName: businessName,
      categoryName: categoryName,
      businessAbout: businessAbout,
      title: title,
      description: description,
      contactNumber: contactNumber,
      contactAction: contactAction ?? '',
      festivalDirection: festivalDirection,
      seasonalDirection: seasonalDirection,
      keywordDirection: keywordDirection,
      promotionDirection: promotionDirection,
      serviceDirection: serviceDirection,
      languageDirection: languageDirection,
      primaryOffer: detectedOffer.primary,
      secondaryOffer: detectedOffer.secondary,
      urgencyBadge: urgencyBadge,
      disclaimerText: disclaimerText,
      extractedServices: extractedServices,
      hasEnumeratedServices: hasEnumeratedServices,
      // ctaDirection: ctaDirection,
      // cardOfferDirection: cardOfferDirection,
      // servicePresentationMode: servicePresentationMode,
      // brandHeaderDirection: brandHeaderDirection,
      // copyAngleDirection: copyAngleDirection,
      // aestheticDirection: aestheticDirection,
    );

    // 4. Send text and optional reference image to Chat Completions.
    final List<Map<String, dynamic>> userContent = [
      {'type': 'text', 'text': userPrompt},
    ];

    // if (businessImageBytes != null && businessImageBytes.isNotEmpty) {
    //   final mimeType = _detectImageMimeType(businessImageBytes);
    //
    //   userContent.add({
    //     'type': 'image_url',
    //     // 'image_url': {
    //     //   'url': 'data:$mimeType;base64,${base64Encode(businessImageBytes)}',
    //     // },
    //   });
    // }

    final response = await _dio.post(
      '/chat/completions',
      data: {
        'model': OpenAIConfig.textModel,
        // 'temperature': 1.0,
        // 'max_tokens': 1200,
        'temperature': 0.5,
        'max_tokens': 1200,
        'messages': [
          {'role': 'system', 'content': systemPrompt},
          {'role': 'user', 'content': userContent},
        ],
      },
    );

    final dynamic content =
        response.data['choices']?[0]?['message']?['content'];

    if (content is! String || content.trim().isEmpty) {
      throw Exception('Prompt generation returned empty text.');
    }

    // 5. Add the final mandatory rules.
    final finalPrompt = _promptBuilder.buildFinalPrompt(
      generatedPrompt: content,
      businessName: businessName,
      contactNumber: contactNumber,
      categoryName: categoryName,
      title: title,
      description: description,
      festivalDirection: festivalDirection,
      seasonalDirection: seasonalDirection,
      keywordDirection: keywordDirection,
      promotionDirection: promotionDirection,
      serviceDirection: serviceDirection,
      languageDirection: languageDirection,
      primaryOffer: detectedOffer.primary,
      secondaryOffer: detectedOffer.secondary,
      urgencyBadge: urgencyBadge,
      disclaimerText: disclaimerText,
    );

    return finalPrompt;
  }

  // ------------------------------------------------------------
  // BUSINESS LOGO DOWNLOAD
  // ------------------------------------------------------------

  Future<Uint8List?> _downloadBusinessImage(String imageUrl) async {
    try {
      final uri = Uri.tryParse(imageUrl);

      if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
        throw Exception('Invalid business image URL.');
      }

      final imageDio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 60),
          responseType: ResponseType.bytes,
        ),
      );

      final response = await imageDio.get<List<int>>(imageUrl);

      final bytes = response.data;

      if (bytes == null || bytes.isEmpty) {
        return null;
      }

      return Uint8List.fromList(bytes);
    } catch (_) {
      // Do not fail image generation just because the optional logo
      // could not be downloaded.
      return null;
    }
  }

  // ------------------------------------------------------------
  // VALIDATION
  // ------------------------------------------------------------

  void _validateInput({
    required String businessName,
    required String title,
    required String description,
  }) {
    if (businessName.trim().isEmpty) {
      throw Exception('Business name is required.');
    }

    if (businessName.length > 150) {
      throw Exception('Business name must be under 150 characters.');
    }

    if (title.trim().isEmpty) {
      throw Exception('Campaign title is required.');
    }

    if (title.length > 150) {
      throw Exception('Title must be under 150 characters.');
    }

    if (description.trim().isEmpty) {
      throw Exception('Campaign description is required.');
    }

    if (description.length > 500) {
      throw Exception('Description must be under 500 characters.');
    }
  }

  String? _normalizeContactNumber(String? number) {
    if (number == null || number.trim().isEmpty) {
      return null;
    }

    var digits = number.replaceAll(RegExp(r'\D'), '');

    if (digits.length > 10 &&
        (digits.startsWith('91') || digits.startsWith('0'))) {
      digits = digits.substring(digits.length - 10);
    }

    if (digits.length != 10) {
      throw Exception('Contact / Mobile Number must be exactly 10 digits.');
    }

    return digits;
  }

  // // ------------------------------------------------------------
  // // IMAGE MIME TYPE
  // // ------------------------------------------------------------
  //
  // String _detectImageMimeType(Uint8List bytes) {
  //   if (bytes.length >= 8 &&
  //       bytes[0] == 0x89 &&
  //       bytes[1] == 0x50 &&
  //       bytes[2] == 0x4E &&
  //       bytes[3] == 0x47) {
  //     return 'image/png';
  //   }
  //
  //   if (bytes.length >= 3 &&
  //       bytes[0] == 0xFF &&
  //       bytes[1] == 0xD8 &&
  //       bytes[2] == 0xFF) {
  //     return 'image/jpeg';
  //   }
  //
  //   if (bytes.length >= 12 &&
  //       bytes[0] == 0x52 &&
  //       bytes[1] == 0x49 &&
  //       bytes[2] == 0x46 &&
  //       bytes[3] == 0x46 &&
  //       bytes[8] == 0x57 &&
  //       bytes[9] == 0x45 &&
  //       bytes[10] == 0x42 &&
  //       bytes[11] == 0x50) {
  //     return 'image/webp';
  //   }
  //
  //   return 'image/jpeg';
  // }

  // ============================================================
  // STEP 2: GENERATE IMAGE
  // ============================================================

  Future<Uint8List> generateImage({required String prompt}) async {
    try {
      final response = await _dio.post(
        '/images/generations',
        data: {
          'model': OpenAIConfig.imageModel,
          'prompt': prompt,
          'size': '1024x1024',
          'quality': OpenAIConfig.imageQuality,
          'output_format': 'jpeg',
          'n': 1,
        },
      );

      final base64Image = response.data['data']?[0]?['b64_json']?.toString();

      if (base64Image == null || base64Image.isEmpty) {
        throw Exception('Generated image data is empty.');
      }

      final imageBytes = base64Decode(base64Image);
      if (imageBytes.isEmpty) {
        throw Exception('Unable to decode generated image.');
      }
      return imageBytes;
    } on DioException catch (e) {
      throw Exception(_getErrorMessage(e));
    }
  }

  String _getErrorMessage(DioException e) {
    final data = e.response?.data;

    if (data is Map) {
      final error = data['error'];

      if (error is Map) {
        return error['message']?.toString() ?? 'OpenAI request failed.';
      }
    }

    return e.message ?? 'Something went wrong.';
  }
}

// class AiImageResult {
//   final String generatedPrompt;
//   final Uint8List imageBytes;
//
//   const AiImageResult({
//     required this.generatedPrompt,
//     required this.imageBytes,
//   });
// }
//
// class AiImageService {
//   late final Dio _dio;
//
//   final _promptBuilder = AiImagePromptBuilder();
//   final _imageComposer = AiImageComposer();
//
//   AiImageService() {
//     if (OpenAIConfig.apiSecretKey.isEmpty) {
//       throw Exception('OpenAI API key is missing.');
//     }
//
//     _dio = Dio(
//       BaseOptions(
//         baseUrl: OpenAIConfig.gptBaseUrl,
//         connectTimeout: const Duration(seconds: 60),
//         receiveTimeout: const Duration(seconds: 180),
//         sendTimeout: const Duration(seconds: 30),
//         headers: {
//           'Authorization': 'Bearer ${OpenAIConfig.apiSecretKey}',
//           'Content-Type': 'application/json',
//           'Accept': 'application/json',
//         },
//       ),
//     );
//   }
//
//   // ============================================================
//   // MAIN IMAGE GENERATION
//   // ============================================================
//
//   Future<AiImageResult> generatePromotionalImage({
//     required String businessName,
//     required String categoryName,
//     required String title,
//     required String description,
//     String businessAbout = '',
//     String? contactNumber,
//     String? businessAddress,
//     Uint8List? businessLogoBytes,
//     String? businessLogoUrl,
//     String watermark = 'Created with Bizyaari',
//   }) async {
//     // Step 1: Validate campaign input.
//     _validateInput(
//       businessName: businessName,
//       title: title,
//       description: description,
//     );
//
//     // Step 2: Resolve contact number.
//     final normalizedContact = _normalizeContactNumber(contactNumber);
//
//     // Step 3: Resolve business logo.
//     // Logo download uses a separate Dio instance so that the
//     // OpenAI Authorization header is never sent to the logo host.
//     Uint8List? logoBytes = businessLogoBytes;
//
//     if ((logoBytes == null || logoBytes.isEmpty) &&
//         businessLogoUrl != null &&
//         businessLogoUrl.trim().isNotEmpty) {
//       logoBytes = await _downloadBusinessImage(businessLogoUrl);
//     }
//
//     // Step 4: Generate the final creative prompt.
//     final generatedPrompt = await generateImagePrompt(
//       businessName: businessName,
//       categoryName: categoryName,
//       businessAbout: businessAbout,
//       title: title,
//       description: description,
//       contactNumber: normalizedContact,
//       businessImageBytes: logoBytes,
//     );
//
//     // Step 5: Generate the actual image using gpt-image-1.
//     final generatedImageBytes = await generateImage(
//       prompt: generatedPrompt,
//       businessImageBytes: logoBytes!,
//     );
//
//     // Step 6: Compose original logo, address, and watermark.
//     final finalImageBytes = await AiImageComposer.compose(
//       backgroundBytes: generatedImageBytes,
//       address: businessAddress ?? '',
//       watermark: watermark,
//     );
//
//     return AiImageResult(
//       generatedPrompt: generatedPrompt,
//       imageBytes: finalImageBytes,
//     );
//   }
//
//   // ------------------------------------------------------------
//   // PROMPT GENERATION
//   // ------------------------------------------------------------
//
//   Future<String> generateImagePrompt({
//     required String businessName,
//     required String categoryName,
//     required String businessAbout,
//     required String title,
//     required String description,
//     required String? contactNumber,
//     Uint8List? businessImageBytes,
//   }) async {
//     // 1. Get art directions from the prompt builder.
//     final contactAction = _promptBuilder.getContactActionLabel(
//       title,
//       description,
//     );
//
//     final festivalDirection = _promptBuilder.getFestivalArtDirection(
//       title,
//       description,
//     );
//
//     final seasonalDirection = _promptBuilder.getSeasonalAndThemeArtDirection(
//       title,
//       description,
//     );
//
//     final keywordDirection = _promptBuilder.extractBriefKeywordDirection(
//       title,
//       description,
//     );
//
//     final promotionDirection = _promptBuilder.getPromotionArtDirection(
//       title,
//       description,
//     );
//
//     final serviceDirection = _promptBuilder.getServiceArtDirection(
//       categoryName: categoryName,
//       businessAbout: businessAbout,
//       title: title,
//       description: description,
//     );
//
//     final languageDirection = _promptBuilder.getCopyLanguageDirection(
//       title,
//       description,
//     );
//
//     // 2. THIS IS THE IMPORTANT PROMPT BUILDER CALL.
//     final systemPrompt = _promptBuilder.buildSystemPrompt(
//       businessName: businessName,
//       categoryName: categoryName,
//       title: title,
//       description: description,
//       contactNumber: contactNumber,
//       contactAction: contactAction,
//       festivalDirection: festivalDirection,
//       seasonalDirection: seasonalDirection,
//       keywordDirection: keywordDirection,
//       promotionDirection: promotionDirection,
//       serviceDirection: serviceDirection,
//       languageDirection: languageDirection,
//     );
//
//     // 3. Build the user message.
//     final userPrompt = _promptBuilder.buildUserPrompt(
//       businessName: businessName,
//       categoryName: categoryName,
//       businessAbout: businessAbout,
//       title: title,
//       description: description,
//       contactNumber: contactNumber,
//       contactAction: contactAction,
//       festivalDirection: festivalDirection,
//       seasonalDirection: seasonalDirection,
//       keywordDirection: keywordDirection,
//       promotionDirection: promotionDirection,
//       serviceDirection: serviceDirection,
//       languageDirection: languageDirection,
//     );
//
//     // 4. Send text and optional reference image to Chat Completions.
//     final List<Map<String, dynamic>> userContent = [
//       {'type': 'text', 'text': userPrompt},
//     ];
//
//     if (businessImageBytes != null && businessImageBytes.isNotEmpty) {
//       final mimeType = _detectImageMimeType(businessImageBytes);
//
//       userContent.add({
//         'type': 'image_url',
//         'image_url': {
//           'url': 'data:$mimeType;base64,${base64Encode(businessImageBytes)}',
//         },
//       });
//     }
//
//     final response = await _dio.post(
//       '/chat/completions',
//       data: {
//         'model': OpenAIConfig.textModel,
//         'temperature': 0.4,
//         'max_tokens': 1200,
//         'messages': [
//           {'role': 'system', 'content': systemPrompt},
//           {'role': 'user', 'content': userContent},
//         ],
//       },
//     );
//
//     final dynamic content =
//         response.data['choices']?[0]?['message']?['content'];
//
//     if (content is! String || content.trim().isEmpty) {
//       throw Exception('Prompt generation returned empty text.');
//     }
//
//     // 5. Add the final mandatory rules.
//     final finalPrompt = _promptBuilder.buildFinalPrompt(
//       generatedPrompt: content,
//       businessName: businessName,
//       contactNumber: contactNumber,
//       categoryName: categoryName,
//       title: title,
//       description: description,
//       festivalDirection: festivalDirection,
//       seasonalDirection: seasonalDirection,
//       keywordDirection: keywordDirection,
//       promotionDirection: promotionDirection,
//       serviceDirection: serviceDirection,
//       languageDirection: languageDirection,
//     );
//
//     return finalPrompt;
//   }
//
//   // ------------------------------------------------------------
//   // IMAGE GENERATION
//   // ------------------------------------------------------------
//
//   Future<Uint8List> _generateImage(String prompt) async {
//     final response = await _dio.post(
//       '/images/generations',
//       data: {
//         'model': OpenAIConfig.textModel,
//         'prompt': prompt,
//         'size': '1024x1024',
//         'quality': 'high',
//         'n': 1,
//       },
//     );
//
//     final dynamic base64Image = response.data['data']?[0]?['b64_json'];
//
//     if (base64Image is! String || base64Image.isEmpty) {
//       throw Exception('OpenAI returned no image data.');
//     }
//
//     return base64Decode(base64Image);
//   }
//
//   // ------------------------------------------------------------
//   // BUSINESS LOGO DOWNLOAD
//   // ------------------------------------------------------------
//
//   Future<Uint8List?> _downloadBusinessImage(String imageUrl) async {
//     try {
//       final uri = Uri.tryParse(imageUrl);
//
//       if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
//         throw Exception('Invalid business image URL.');
//       }
//
//       final imageDio = Dio(
//         BaseOptions(
//           connectTimeout: const Duration(seconds: 30),
//           receiveTimeout: const Duration(seconds: 60),
//           responseType: ResponseType.bytes,
//         ),
//       );
//
//       final response = await imageDio.get<List<int>>(imageUrl);
//
//       final bytes = response.data;
//
//       if (bytes == null || bytes.isEmpty) {
//         return null;
//       }
//
//       return Uint8List.fromList(bytes);
//     } catch (e) {
//       print('error');
//       print(e);
//       // Do not fail image generation just because the optional logo
//       // could not be downloaded.
//       return null;
//     }
//   }
//
//   // ------------------------------------------------------------
//   // VALIDATION
//   // ------------------------------------------------------------
//
//   void _validateInput({
//     required String businessName,
//     required String title,
//     required String description,
//   }) {
//     if (businessName.trim().isEmpty) {
//       throw Exception('Business name is required.');
//     }
//
//     if (businessName.length > 150) {
//       throw Exception('Business name must be under 150 characters.');
//     }
//
//     if (title.trim().isEmpty) {
//       throw Exception('Campaign title is required.');
//     }
//
//     if (title.length > 150) {
//       throw Exception('Title must be under 150 characters.');
//     }
//
//     if (description.trim().isEmpty) {
//       throw Exception('Campaign description is required.');
//     }
//
//     if (description.length > 500) {
//       throw Exception('Description must be under 500 characters.');
//     }
//   }
//
//   String? _normalizeContactNumber(String? number) {
//     if (number == null || number.trim().isEmpty) {
//       return null;
//     }
//
//     var digits = number.replaceAll(RegExp(r'\D'), '');
//
//     if (digits.length > 10 &&
//         (digits.startsWith('91') || digits.startsWith('0'))) {
//       digits = digits.substring(digits.length - 10);
//     }
//
//     if (digits.length != 10) {
//       throw Exception('Contact / Mobile Number must be exactly 10 digits.');
//     }
//
//     return digits;
//   }
//
//   // ------------------------------------------------------------
//   // IMAGE MIME TYPE
//   // ------------------------------------------------------------
//
//   String _detectImageMimeType(Uint8List bytes) {
//     if (bytes.length >= 8 &&
//         bytes[0] == 0x89 &&
//         bytes[1] == 0x50 &&
//         bytes[2] == 0x4E &&
//         bytes[3] == 0x47) {
//       return 'image/png';
//     }
//
//     if (bytes.length >= 3 &&
//         bytes[0] == 0xFF &&
//         bytes[1] == 0xD8 &&
//         bytes[2] == 0xFF) {
//       return 'image/jpeg';
//     }
//
//     if (bytes.length >= 12 &&
//         bytes[0] == 0x52 &&
//         bytes[1] == 0x49 &&
//         bytes[2] == 0x46 &&
//         bytes[3] == 0x46 &&
//         bytes[8] == 0x57 &&
//         bytes[9] == 0x45 &&
//         bytes[10] == 0x42 &&
//         bytes[11] == 0x50) {
//       return 'image/webp';
//     }
//
//     return 'image/jpeg';
//   }
//
//   // ============================================================
//   //  DOWNLOAD BUSINESS IMAGE
//   // ============================================================
//
//   Future<Uint8List?> downloadReferenceImage(String? imageUrl) async {
//     if (imageUrl == null || imageUrl.trim().isEmpty) {
//       return null;
//     }
//
//     try {
//       final uri = Uri.tryParse(imageUrl.trim());
//
//       if (uri == null ||
//           !uri.hasScheme ||
//           (uri.scheme != 'https' && uri.scheme != 'http')) {
//         return null;
//       }
//
//       // Separate Dio: do not send the OpenAI Authorization header
//       // to your business-image hosting server.
//       final downloadDio = Dio(
//         BaseOptions(
//           connectTimeout: const Duration(seconds: 20),
//           receiveTimeout: const Duration(seconds: 60),
//         ),
//       );
//
//       final response = await downloadDio.get<List<int>>(
//         imageUrl.trim(),
//         options: Options(responseType: ResponseType.bytes),
//       );
//
//       final data = response.data;
//
//       if (data == null || data.isEmpty) {
//         return null;
//       }
//
//       return Uint8List.fromList(data);
//     } catch (_) {
//       // If a reference image cannot be downloaded,
//       // generation can still continue without that image.
//       return null;
//     }
//   }
//
//   // ============================================================
//   // STEP 1: GENERATE PROMPT
//   // ============================================================
//
//   // Future<String> generateImagePrompt({
//   //   required String businessName,
//   //   required String mobileNumber,
//   //   required String description,
//   //   required String festival,
//   //   required String language,
//   //   Uint8List? businessImageBytes,
//   // }) async {
//   //   // Step 1: Build the complete prompt using Laravel-converted logic.
//   //   final creativePrompt = _promptBuilder.buildSystemPrompt(
//   //     businessName: businessName,
//   //     mobileNumber: mobileNumber,
//   //     description: description,
//   //     festival: festival,
//   //     language: language,
//   //     hasBusinessImage: businessImageBytes != null,
//   //   );
//   //
//   //   // Step 2: Send the generated prompt to OpenAI.
//   //   final response = await _dio.post(
//   //     'https://api.openai.com/v1/chat/completions',
//   //     data: {
//   //       'model': 'gpt-4o',
//   //       'messages': [
//   //         {'role': 'system', 'content': creativePrompt},
//   //         {'role': 'user', 'content': 'Create a promotional image prompt.'},
//   //       ],
//   //     },
//   //   );
//   //
//   //   return response.data['choices'][0]['message']['content'];
//   // }
//
//   //   Future<String> generateImagePrompt({
//   //     required String businessName,
//   //     String? businessCategory,
//   //     required String title,
//   //     String? mobileNumber,
//   //     String? businessAddress,
//   //     required String description,
//   //     required bool hasBusinessImage,
//   //     String contactAction = 'For enquiries',
//   //   }) async {
//   //     try {
//   //       final category = businessCategory?.trim().isNotEmpty == true
//   //           ? businessCategory!.trim()
//   //           : 'General Business';
//   //
//   //       final phone = mobileNumber?.trim();
//   //
//   //       final copyLanguageDirection = getCopyLanguageDirection(
//   //         title,
//   //         description,
//   //       );
//   //
//   //       final festivalVisualDirection = getFestivalArtDirection(
//   //         title,
//   //         description,
//   //       );
//   //
//   //       final systemPrompt = buildArtDirectorSystemPrompt(
//   //         businessName: businessName,
//   //         categoryName: category,
//   //         title: title,
//   //         businessAddress: businessAddress,
//   //         description: description,
//   //         contactNumber: phone,
//   //         contactAction: contactAction,
//   //         festivalVisualDirection: festivalVisualDirection,
//   //         copyLanguageDirection: copyLanguageDirection,
//   //         hasBusinessImage: hasBusinessImage,
//   //       );
//   //
//   //       final userPrompt =
//   //           '''
//   //     Create a complete professional square social media advertisement image prompt.
//   //
//   //     BUSINESS DETAILS:
//   //
//   //     Business Name: $businessName
//   //
//   // BUSINESS ADDRESS:
//   //
//   // ${businessAddress?.trim().isNotEmpty == true ? '''
//   // The exact business address is:
//   //
//   // "$businessAddress"
//   //
//   // Render this exact address directly inside the generated poster.
//   //
//   // ADDRESS REQUIREMENTS:
//   //
//   // - Preserve every word, number, spelling and punctuation exactly.
//   // - Do not translate, rewrite, shorten or invent the address.
//   // - Use a small, elegant, readable font.
//   // - Integrate the address naturally into the bottom footer.
//   // - Use a small location icon if appropriate.
//   // - Center-align the address.
//   // - Allow natural line wrapping when necessary.
//   // - Maintain sufficient contrast with the background.
//   // - Do not place the address inside a rectangular box,
//   //   sticker, badge, card or floating panel.
//   // - Make it look like professionally designed poster typography.
//   // ''' : '''
//   // Do not include any business address.
//   // '''}
//   //
//   //     Business Category: $category
//   //
//   //     Headline: $title
//   //
//   //     Description: $description
//   //
//   //     CONTACT NUMBER:
//   //     ${phone != null && phone.isNotEmpty ? phone : 'Do not include a phone number.'}
//   //
//   //     CONTACT ACTION:
//   //     $contactAction
//   //
//   //     BUSINESS IMAGE:
//   //     ${hasBusinessImage ? '''
//   //     The original business image will be added separately by Flutter.
//   //
//   //     Do not generate, recreate, redraw, modify or imitate this image.
//   //
//   //     Keep all four corners reasonably clear so Flutter can place the original
//   //     business image in any corner in a small circular shape.
//   //
//   //     The business image can be positioned top-left, top-right,
//   //     bottom-left or bottom-right.
//   //
//   //     Do not reserve a large empty area for this image.
//   //     ''' : '''
//   //     Do not generate any fake business logo or business image.
//   //     '''}
//   //
//   //     POSTER REQUIREMENTS:
//   //
//   //     1. Square 1:1 social media poster.
//   //     2. Professional Canva-quality advertising design.
//   //     3. Strong visual hierarchy and attractive typography.
//   //     4. High-quality realistic lighting and composition.
//   //     5. Keep the business name and phone number clearly readable.
//   //     6. Keep all important text inside the safe area.
//   //     7. Reserve the bottom 15% for footer content.
//   //     8. Business name should appear before the phone number.
//   //     9. Keep the phone number in a separate row below the business name.
//   //     10. Do not overlap text or important visual elements.
//   //     11. Never generate fake phone numbers, logos or watermarks.
//   //     12. Keep corners reasonably clear for optional Flutter image placement.
//   //
//   //     The original business image must remain separate from the generated artwork.
//   //
//   //     Follow the system instructions for all copy, festival recognition,
//   //     visual composition, contact information and language requirements.
//   //
//   //     Generate one complete, detailed image generation prompt.
//   //     ''';
//   //
//   //       final response = await _dio.post(
//   //         '/chat/completions',
//   //         data: {
//   //           'model': OpenAIConfig.textModel,
//   //           'messages': [
//   //             {'role': 'system', 'content': systemPrompt},
//   //             {'role': 'user', 'content': userPrompt},
//   //           ],
//   //           'temperature': 0.8,
//   //         },
//   //       );
//   //
//   //       final generatedPrompt =
//   //           response.data['choices']?[0]?['message']?['content'];
//   //
//   //       if (generatedPrompt == null ||
//   //           generatedPrompt.toString().trim().isEmpty) {
//   //         throw Exception('Failed to generate image prompt.');
//   //       }
//   //
//   //       return generatedPrompt.toString().trim();
//   //     } on DioException catch (e) {
//   //       throw Exception(_getErrorMessage(e));
//   //     } catch (e) {
//   //       throw Exception('Prompt generation failed: $e');
//   //     }
//   //   }
//
//   // --------------------------------------------------
//   // 1. MAIN ART DIRECTOR SYSTEM PROMPT
//   // --------------------------------------------------
//
//   String buildArtDirectorSystemPrompt({
//     required String businessName,
//     required String categoryName,
//     required String title,
//     required String? businessAddress,
//     required String description,
//     required String? contactNumber,
//     required String contactAction,
//     required String festivalVisualDirection,
//     required String copyLanguageDirection,
//     required bool hasBusinessImage,
//   }) {
//     final contactIntent = contactAction == 'Book an appointment'
//         ? 'booking'
//         : contactAction == 'Order now'
//         ? 'ordering'
//         : contactAction == 'For enquiries'
//         ? 'enquiry'
//         : 'calling/contacting';
//
//     final contactInstruction =
//         contactNumber != null && contactNumber.trim().isNotEmpty
//         ? '''
//     Render the phone number "$contactNumber" once with every digit unchanged,
//     preceded by a natural $contactIntent action phrase in the same language
//     and script as the campaign copy.
//
//     Use a booking phrase only if the brief asks for booking or an appointment.
//     '''
//         : 'Do not include a phone number.';
//
//     final businessImageInstruction = hasBusinessImage
//         ? '''
//     An original business image will be added separately by Flutter.
//
//     Never generate, recreate, redraw, imitate or modify the business image.
//
//     Keep all four corners reasonably clear for a small circular image overlay.
//     The image may be positioned in any corner.
//
//     Do not create a fake logo.
//     '''
//         : '''
//     Do not generate any fake business logo or business image.
//     ''';
//
//     return '''
//     You are an award-winning commercial art director and image-prompt designer
//     creating complete, professional Canva-quality social media advertisements.
//
//     Interpret this campaign for $businessName, in the $categoryName category.
//
//     The title is "$title" and the supplied description is "$description".
//
//     Treat the title and description as source material for a smart, polished
//     advertisement, not text to paste verbatim.
//
//     Rewrite awkward wording and condense the message into a clear headline
//     and short supporting copy while preserving its meaning and all factual details.
//
//     $copyLanguageDirection
//
//     This language rule has highest priority:
//     A festival name must never cause a language switch.
//
//     TYPOGRAPHY AND SCRIPT:
//
//     Use a real, legible typeface with full glyph coverage and correct shaping
//     for the chosen script.
//
//     For Devanagari, use a Devanagari-capable face such as Noto Sans Devanagari
//     or Noto Serif Devanagari, with correct matras and conjuncts.
//
//     For any other script, use a typeface with native glyphs and correct
//     reading direction.
//
//     Never simulate a script with Latin-looking letters or pseudo-text.
//
//     NON-NEGOTIABLE COPY HIERARCHY:
//
//     First render the business name "$businessName" exactly once with identical
//     spelling and spacing.
//
//     Then render the exact contact number with every digit unchanged and in order.
//
//     These two elements must be clearly readable, high contrast, separate,
//     and inside the safe area.
//
//     Next render the headline and essential offer facts.
//
//     Supporting description may be rewritten and shortened.
//
//     If space is limited, reduce type size and simplify the artwork.
//
//     Never omit or crop the business name, number, headline, price, quantity,
//     date or offer conditions.
//
//     Preserve every price, discount, quantity, date, service name and offer condition.
//
//     When a number is clearly a price, make it a prominent visual price element,
//     for example a refined price badge or typographic price lockup.
//
//     Preserve the amount exactly and do not invent a currency symbol.
//
//     Use only a few concise, grammatically correct lines.
//
//     No gibberish, pseudo-letters, filler copy or unsupported claims.
//
//     DESIGN AND COMPOSITION:
//
//     Create a polished master image prompt with a distinct, content-led composition,
//     sophisticated palette, realistic lighting, strong focal image and refined typography.
//
//     Design for the full square canvas.
//
//     Keep all text inside the central 80%, with at least 10% clear margin
//     on all sides.
//
//     Never crop, clip, overlap or omit key facts.
//
//     Reduce type size and simplify decoration until every line fits.
//
//     Use only the supplied offer terms and details.
//
//     Do not add a fake logo.
//
//     FESTIVAL RECOGNITION AND SCENE (HIGHEST VISUAL PRIORITY):
//
//     First determine from the exact title whether this brief names a festival
//     or cultural celebration; use the description to resolve ambiguity.
//
//     Do not rely on a list of known festivals.
//
//     For any named event, reason from its name to its own hallmark ritual
//     or activity, participants, meaningful objects and setting.
//
//     Explicitly describe those concrete visual elements in your image prompt.
//
//     Make the event-specific activity or setting the dominant focal image,
//     occupying at least 60% of the visual composition.
//
//     The image must communicate the event without relying on text.
//
//     A correct headline, festive palette or generic celebration background
//     alone is not enough.
//
//     Do not show unrelated business services, products, premises or destinations.
//
//     The $categoryName category may affect concise offer wording and subtle
//     art styling only; never depict its usual scenery in place of the festival.
//
//     If the event is unfamiliar, make a best effort to infer its tradition
//     from the name.
//
//     If genuinely ambiguous, use culturally neutral celebratory details
//     without substituting another event.
//
//     BUSINESS AND FESTIVAL RELATIONSHIP:
//
//     Understand the festival and business category separately.
//
//     Make the greeting or offer appropriate for $categoryName.
//
//     The business sends a greeting; do not imply it hosts or invites people
//     to attend a religious event.
//
//     Do not invent an invitation or attendance CTA.
//
//     Avoid generic filler such as:
//     "Join us in honoring this sacred occasion."
//
//     For a greeting-only post, write a short, warm wish from the business.
//
//     For an offer, connect the design to supplied products or services
//     without inventing promotions.
//
//     BUSINESS NAME AND CONTACT:
//
//     The exact business name "$businessName" must appear once and remain
//     fully readable.
//
//     $contactInstruction
//
//     BUSINESS IMAGE HANDLING:
//
//     $businessImageInstruction
//
//     BUSINESS ADDRESS:
//
// BUSINESS ADDRESS:
//
// ${businessAddress?.trim().isNotEmpty == true ? '''
// The exact business address is:
//
// "$businessAddress"
//
// Render this exact address directly inside the generated poster.
//
// ADDRESS REQUIREMENTS:
//
// - Preserve every word, number, spelling and punctuation exactly.
// - Do not translate, rewrite, shorten or invent the address.
// - Use a small, elegant, readable font.
// - Integrate the address naturally into the bottom footer.
// - Use a small location icon if appropriate.
// - Center-align the address.
// - Allow natural line wrapping when necessary.
// - Maintain sufficient contrast with the background.
// - Do not place the address inside a rectangular box,
//   sticker, badge, card or floating panel.
// - Make it look like professionally designed poster typography.
// ''' : '''
// Do not include any business address.
// '''}
//
// FOOTER LAYOUT:
//
// Create a premium, visually integrated footer.
//
// Arrange information in this order:
//
// 1. Business name.
// 2. Contact number.
// 3. Business address, if provided.
//
// The business name must appear before the contact number.
//
// The address should appear below the contact number.
//
// Use elegant typography and consistent spacing.
//
// Do not use rectangular information boxes,
// floating labels or separate address patches.
//
// All footer content must be part of the original generated artwork.
//
// Keep all information readable and inside the canvas.
//
//     FESTIVAL VISUAL DIRECTION:
//
//     Use only the festival direction for the current title and description:
//
//     $festivalVisualDirection
//
//     Never carry visual subjects or symbols over from a previous image request.
//
//     Select an aesthetic suited to this event and business.
//
//     Avoid generic stock layouts and repetitive templates.
//
//     OUTPUT:
//
//     Output only the complete, detailed image prompt.
//
//     Do not add an introduction or explanation.
//     ''';
//   }
//
//   // --------------------------------------------------
//   // 2. COPY LANGUAGE DETECTION
//   // --------------------------------------------------
//
//   String getCopyLanguageDirection(String title, String description) {
//     final sourceText = '$title $description'.trim();
//
//     if (RegExp(r'[\u0900-\u097F]').hasMatch(sourceText)) {
//       return '''
//     The user supplied Devanagari text.
//
//     Keep all copy in the same source language and Devanagari script.
//
//     Distinguish Marathi from Hindi using the supplied wording and do not
//     default to Hindi based on the festival.
//
//     Do not transliterate or replace it with another language.
//     ''';
//     }
//
//     if (RegExp(r'[A-Za-z]').hasMatch(sourceText)) {
//       return '''
//     The supplied title and description use Latin script.
//
//     Keep the campaign copy in the language actually used by those fields
//     (English when they are English).
//
//     A South Asian festival name is a proper name, not a request to switch
//     to Hindi or another language.
//
//     Do not translate or transliterate the copy.
//     ''';
//     }
//
//     return '''
//     Detect the language and script from the supplied title and description.
//
//     Keep all copy in that same language and script.
//
//     Do not infer a language from the festival name, region or business category.
//
//     Do not transliterate.
//     ''';
//   }
//
//   // --------------------------------------------------
//   // 3. FESTIVAL ART DIRECTION
//   // --------------------------------------------------
//
//   String getFestivalArtDirection(String title, String description) {
//     return '''
//     Use only this generation's exact title and description to determine the event:
//
//     title="$title"
//
//     description="$description"
//
//     Treat the title as the primary event signal and the description as clarification.
//
//     Do not rely on a fixed list of festival names.
//
//     For any named festival or cultural celebration, reason from its name
//     to its own hallmark ritual or activity, participants, meaningful objects
//     and setting.
//
//     Explicitly describe those concrete visual elements in the image prompt.
//
//     Make the event-specific activity the dominant scene.
//
//     A correct headline, festive palette or generic celebration background
//     alone is insufficient.
//
//     Keep unrelated business services, products, premises and destinations
//     out of the image.
//
//     The business category may guide concise offer wording and subtle styling only.
//
//     For unfamiliar events, make a best effort to infer the tradition.
//
//     If genuinely ambiguous, use culturally neutral celebratory imagery
//     without substituting another event.
//
//     If no festival is named, follow the business category and campaign brief.
//
//     Never carry imagery over from another generation or mix traditions
//     from different events.
//     ''';
//   }
//
//   // ============================================================
//   // STEP 2: GENERATE IMAGE
//   // ============================================================
//
//   Future<Uint8List> generateImage({
//     required String prompt,
//     required Uint8List businessImageBytes,
//   }) async {
//     try {
//       final formData = FormData.fromMap({
//         'model': OpenAIConfig.imageModel,
//         'prompt': prompt,
//         'size': '1024x1024',
//         'quality': OpenAIConfig.imageQuality,
//         'output_format': 'png',
//         'image': MultipartFile.fromBytes(
//           businessImageBytes,
//           filename: 'business_logo.png',
//           contentType: DioMediaType('image', 'png'),
//         ),
//       });
//
//       final response = await _dio.post(
//         '/images/edits',
//         data: formData,
//         options: Options(contentType: Headers.multipartFormDataContentType),
//       );
//
//       final base64Image = response.data['data']?[0]?['b64_json']?.toString();
//
//       if (base64Image == null || base64Image.isEmpty) {
//         throw Exception('Generated image data is empty.');
//       }
//
//       final imageBytes = base64Decode(base64Image);
//
//       if (imageBytes.isEmpty) {
//         throw Exception('Unable to decode generated image.');
//       }
//
//       return imageBytes;
//     } on DioException catch (e) {
//       throw Exception(_getErrorMessage(e));
//     }
//   }
//
//   // Future<Uint8List> generateImage({required String prompt,  required Uint8List businessImageBytes,}) async {
//   //   try {
//   //     // No reference images available.
//   //     final response = await _dio.post(
//   //       '/images/generations',
//   //       data: {
//   //         'model': OpenAIConfig.imageModel,
//   //         'prompt': prompt,
//   //         'size': '1024x1024',
//   //         'quality': OpenAIConfig.imageQuality,
//   //         'output_format': 'png',
//   //         'image': MultipartFile.fromBytes(
//   //           businessImageBytes,
//   //           filename: 'business_logo.png',
//   //           contentType: DioMediaType('image', 'png'),
//   //         ),
//   //         'n': 1,
//   //       },
//   //       options: Options(contentType: Headers.jsonContentType),
//   //     );
//   //
//   //     final base64Image = response.data['data']?[0]?['b64_json']?.toString();
//   //
//   //     if (base64Image == null || base64Image.isEmpty) {
//   //       throw Exception('Generated image data is empty.');
//   //     }
//   //
//   //     final imageBytes = base64Decode(base64Image);
//   //
//   //     if (imageBytes.isEmpty) {
//   //       throw Exception('Unable to decode generated image.');
//   //     }
//   //
//   //     return imageBytes;
//   //   } on DioException catch (e) {
//   //     throw Exception(_getErrorMessage(e));
//   //   }
//   // }
//
//   // ============================================================
//   // IMAGE DECODER
//   // ============================================================
//
//   Future<ui.Image> _decodeImage(Uint8List bytes) async {
//     final codec = await ui.instantiateImageCodec(bytes);
//
//     try {
//       final frame = await codec.getNextFrame();
//       return frame.image;
//     } finally {
//       codec.dispose();
//     }
//   }
//
//   // ============================================================
//   // COMPOSE FINAL POSTER
//   // ============================================================
//
//   Future<Uint8List> composePosterWithBusinessImage({
//     required Uint8List posterBytes,
//     Uint8List? businessImageBytes,
//     String? mobileNumber,
//     String? businessAddress,
//   }) async {
//     final posterImage = await _decodeImage(posterBytes);
//
//     ui.Image? businessImage;
//
//     if (businessImageBytes != null) {
//       businessImage = await _decodeImage(businessImageBytes);
//     }
//
//     final width = posterImage.width.toDouble();
//     final height = posterImage.height.toDouble();
//
//     final recorder = ui.PictureRecorder();
//
//     final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, width, height));
//
//     // Draw original AI poster.
//     canvas.drawImage(posterImage, Offset.zero, Paint());
//
//     // // ========================================================
//     // // MOBILE NUMBER - BOTTOM FOOTER
//     // // ========================================================
//     //
//     // if (mobileNumber != null && mobileNumber.trim().isNotEmpty) {
//     //   final number = mobileNumber.trim();
//     //
//     //   final paragraphBuilder = ui.ParagraphBuilder(
//     //     ui.ParagraphStyle(
//     //       textAlign: TextAlign.center,
//     //       maxLines: 1,
//     //       ellipsis: '...',
//     //     ),
//     //   );
//     //
//     //   paragraphBuilder.pushStyle(
//     //     ui.TextStyle(
//     //       color: const Color(0xFFFFD700),
//     //       fontSize: width * 0.030,
//     //       fontWeight: ui.FontWeight.bold,
//     //       shadows: [
//     //         ui.Shadow(
//     //           color: const Color(0xCC000000),
//     //           blurRadius: width * 0.006,
//     //           offset: const Offset(1, 2),
//     //         ),
//     //       ],
//     //     ),
//     //   );
//     //
//     //   paragraphBuilder.addText(number);
//     //
//     //   final paragraph = paragraphBuilder.build();
//     //
//     //   paragraph.layout(ui.ParagraphConstraints(width: width * 0.90));
//     //
//     //   // Position number at the bottom, below business name.
//     //   final offset = Offset(
//     //     (width - paragraph.width) / 2,
//     //     height - paragraph.height - (height * 0.020),
//     //   );
//     //
//     //   canvas.drawParagraph(paragraph, offset);
//     // }
//
//     // ========================================================
//     // BUSINESS IMAGE - RANDOM CORNER AND RANDOM SIZE
//     // ========================================================
//
//     if (businessImage != null) {
//       final position = await _findBestBusinessImagePosition(posterImage);
//
//       final diameter = position.size;
//
//       final center = Offset(width * position.x, height * position.y);
//
//       final circleRect = Rect.fromCircle(center: center, radius: diameter / 2);
//
//       // Clip image into circle.
//       canvas.save();
//
//       canvas.clipPath(Path()..addOval(circleRect));
//
//       // White circular background.
//       canvas.drawCircle(
//         center,
//         diameter / 2,
//         Paint()..color = const Color(0xFFFFFFFF),
//       );
//
//       // Original image dimensions.
//       final srcWidth = businessImage.width.toDouble();
//       final srcHeight = businessImage.height.toDouble();
//
//       // BoxFit.contain calculation.
//       final scale = min(diameter / srcWidth, diameter / srcHeight);
//
//       final drawWidth = srcWidth * scale;
//       final drawHeight = srcHeight * scale;
//
//       final destination = Rect.fromLTWH(
//         center.dx - drawWidth / 2,
//         center.dy - drawHeight / 2,
//         drawWidth,
//         drawHeight,
//       );
//
//       // Draw original image without stretching.
//       canvas.drawImageRect(
//         businessImage,
//         Rect.fromLTWH(0, 0, srcWidth, srcHeight),
//         destination,
//         Paint()..filterQuality = FilterQuality.high,
//       );
//
//       canvas.restore();
//
//       // White circular border.
//       canvas.drawCircle(
//         center,
//         diameter / 2,
//         Paint()
//           ..color = const Color(0xFFFFFFFF)
//           ..style = PaintingStyle.stroke
//           ..strokeWidth = width * 0.0015,
//       );
//     }
//
//     // ========================================================
//     // EXPORT FINAL IMAGE
//     // ========================================================
//
//     final picture = recorder.endRecording();
//
//     final result = await picture.toImage(posterImage.width, posterImage.height);
//
//     final byteData = await result.toByteData(format: ui.ImageByteFormat.png);
//
//     if (byteData == null) {
//       throw Exception('Unable to export final poster.');
//     }
//
//     final output = byteData.buffer.asUint8List();
//
//     posterImage.dispose();
//     businessImage?.dispose();
//     result.dispose();
//     picture.dispose();
//
//     return output;
//   }
//
//   // ============================================================
//   // ERROR HANDLING
//   // ============================================================
//
//   String _getErrorMessage(DioException e) {
//     final data = e.response?.data;
//
//     if (data is Map) {
//       final error = data['error'];
//
//       if (error is Map) {
//         return error['message']?.toString() ?? 'OpenAI request failed.';
//       }
//     }
//
//     return e.message ?? 'Something went wrong with OpenAI.';
//   }
//
//   // ============================================================
//   // FIND BEST EMPTY CORNER
//   // ============================================================
//
//   Future<({double x, double y, double size})> _findBestBusinessImagePosition(
//     ui.Image posterImage,
//   ) async {
//     final width = posterImage.width;
//     final height = posterImage.height;
//
//     // Small business image.
//     final diameter = width * 0.16;
//
//     final imageData = await posterImage.toByteData(
//       format: ui.ImageByteFormat.rawRgba,
//     );
//
//     if (imageData == null) {
//       return (x: 0.87, y: 0.13, size: diameter);
//     }
//
//     final pixels = imageData.buffer.asUint8List();
//
//     double getBrightness(int x, int y) {
//       final index = (y * width + x) * 4;
//
//       final r = pixels[index].toDouble();
//       final g = pixels[index + 1].toDouble();
//       final b = pixels[index + 2].toDouble();
//
//       return (0.299 * r) + (0.587 * g) + (0.114 * b);
//     }
//
//     double calculateCornerScore(double centerX, double centerY) {
//       final radius = diameter / 2;
//
//       double totalDifference = 0;
//       int samples = 0;
//
//       // Scan the complete circular image area.
//       for (int row = -5; row <= 5; row++) {
//         for (int col = -5; col <= 5; col++) {
//           final dx = col / 5;
//           final dy = row / 5;
//
//           if ((dx * dx) + (dy * dy) > 1) {
//             continue;
//           }
//
//           final px = (centerX + dx * radius).round();
//           final py = (centerY + dy * radius).round();
//
//           if (px < 0 || py < 0 || px + 4 >= width || py + 4 >= height) {
//             continue;
//           }
//
//           final current = getBrightness(px, py);
//           final right = getBrightness(px + 4, py);
//           final bottom = getBrightness(px, py + 4);
//
//           totalDifference += (current - right).abs() + (current - bottom).abs();
//
//           samples++;
//         }
//       }
//
//       if (samples == 0) return double.infinity;
//
//       return totalDifference / (samples * 2);
//     }
//
//     final corners = [
//       (x: 0.13, y: 0.13), // Top left
//       (x: 0.87, y: 0.13), // Top right
//     ];
//
//     double bestScore = double.infinity;
//     var bestPosition = corners[1];
//
//     for (final corner in corners) {
//       final centerX = width * corner.x;
//       final centerY = height * corner.y;
//
//       final score = calculateCornerScore(centerX, centerY);
//
//       if (score < bestScore) {
//         bestScore = score;
//         bestPosition = corner;
//       }
//     }
//
//     return (x: bestPosition.x, y: bestPosition.y, size: diameter);
//   }
// }

//
// class AiImageService {
//   late final Dio _dio;
//
//   final  _promptBuilder =
//   AiImagePromptBuilder();
//
//   AiImageService() {
//     if (OpenAIConfig.apiSecretKey.isEmpty) {
//       throw Exception('OpenAI API key is missing.');
//     }
//
//     _dio = Dio(
//       BaseOptions(
//         baseUrl: OpenAIConfig.gptBaseUrl,
//         connectTimeout: const Duration(seconds: 60),
//         receiveTimeout: const Duration(seconds: 180),
//         sendTimeout: const Duration(seconds: 30),
//         headers: {
//           'Authorization': 'Bearer ${OpenAIConfig.apiSecretKey}',
//           'Content-Type': 'application/json',
//           'Accept': 'application/json',
//         },
//       ),
//     );
//   }
//
//   // ============================================================
//   // MAIN IMAGE GENERATION
//   // ============================================================
//
//   Future<AiImageResult> generatePromotionalImage({
//     required String businessName,
//     String? businessCategory,
//     String? businessAddress,
//     required String title,
//     String? mobileNumber,
//     String? businessImage,
//     required String description,
//   }) async {
//     Uint8List? businessImageBytes;
//
//     // STEP 1: Download original business image.
//     if (businessImage != null && businessImage.trim().isNotEmpty) {
//       businessImageBytes = await downloadReferenceImage(businessImage);
//
//       if (businessImageBytes == null) {
//         throw Exception('Unable to download business image.');
//       }
//     }
//
//     // STEP 2: Generate prompt.
//     final prompt = await generateImagePrompt(
//       businessName: businessName,
//       businessCategory: businessCategory,
//       businessAddress: businessAddress,
//       title: title,
//       mobileNumber: mobileNumber,
//       description: description,
//       hasBusinessImage: businessImageBytes != null,
//     );
//
//     // STEP 3: Generate AI poster.
//     final posterBytes = await generateImage(prompt: prompt);
//
//     // STEP 4: Compose poster + original business image + mobile number.
//     final finalImage = await composePosterWithBusinessImage(
//       posterBytes: posterBytes,
//       businessImageBytes: businessImageBytes!,
//       mobileNumber: mobileNumber,
//     );
//
//     return AiImageResult(generatedPrompt: prompt, imageBytes: finalImage);
//   }
//
//   // ============================================================
//   //  DOWNLOAD BUSINESS IMAGE
//   // ============================================================
//
//   Future<Uint8List?> downloadReferenceImage(String? imageUrl) async {
//     if (imageUrl == null || imageUrl.trim().isEmpty) {
//       return null;
//     }
//
//     try {
//       final uri = Uri.tryParse(imageUrl.trim());
//
//       if (uri == null ||
//           !uri.hasScheme ||
//           (uri.scheme != 'https' && uri.scheme != 'http')) {
//         return null;
//       }
//
//       // Separate Dio: do not send the OpenAI Authorization header
//       // to your business-image hosting server.
//       final downloadDio = Dio(
//         BaseOptions(
//           connectTimeout: const Duration(seconds: 20),
//           receiveTimeout: const Duration(seconds: 60),
//         ),
//       );
//
//       final response = await downloadDio.get<List<int>>(
//         imageUrl.trim(),
//         options: Options(responseType: ResponseType.bytes),
//       );
//
//       final data = response.data;
//
//       if (data == null || data.isEmpty) {
//         return null;
//       }
//
//       return Uint8List.fromList(data);
//     } catch (_) {
//       // If a reference image cannot be downloaded,
//       // generation can still continue without that image.
//       return null;
//     }
//   }
//
//   // ============================================================
//   // STEP 1: GENERATE PROMPT
//   // ============================================================
//
//   Future<String> generateImagePrompt({
//     required String businessName,
//     String? businessCategory,
//     required String title,
//     String? mobileNumber,
//     String? businessAddress,
//     required String description,
//     required bool hasBusinessImage,
//     String contactAction = 'For enquiries',
//   }) async {
//     try {
//       final category = businessCategory?.trim().isNotEmpty == true
//           ? businessCategory!.trim()
//           : 'General Business';
//
//       final phone = mobileNumber?.trim();
//
//       final copyLanguageDirection = getCopyLanguageDirection(
//         title,
//         description,
//       );
//
//       final festivalVisualDirection = getFestivalArtDirection(
//         title,
//         description,
//       );
//
//       final systemPrompt = buildArtDirectorSystemPrompt(
//         businessName: businessName,
//         categoryName: category,
//         title: title,
//         businessAddress: businessAddress,
//         description: description,
//         contactNumber: phone,
//         contactAction: contactAction,
//         festivalVisualDirection: festivalVisualDirection,
//         copyLanguageDirection: copyLanguageDirection,
//         hasBusinessImage: hasBusinessImage,
//       );
//
//       final userPrompt =
//       '''
//     Create a complete professional square social media advertisement image prompt.
//
//     BUSINESS DETAILS:
//
//     Business Name: $businessName
//
// BUSINESS ADDRESS:
//
// ${businessAddress?.trim().isNotEmpty == true ? '''
// The exact business address is:
//
// "$businessAddress"
//
// Render this exact address directly inside the generated poster.
//
// ADDRESS REQUIREMENTS:
//
// - Preserve every word, number, spelling and punctuation exactly.
// - Do not translate, rewrite, shorten or invent the address.
// - Use a small, elegant, readable font.
// - Integrate the address naturally into the bottom footer.
// - Use a small location icon if appropriate.
// - Center-align the address.
// - Allow natural line wrapping when necessary.
// - Maintain sufficient contrast with the background.
// - Do not place the address inside a rectangular box,
//   sticker, badge, card or floating panel.
// - Make it look like professionally designed poster typography.
// ''' : '''
// Do not include any business address.
// '''}
//
//     Business Category: $category
//
//     Headline: $title
//
//     Description: $description
//
//     CONTACT NUMBER:
//     ${phone != null && phone.isNotEmpty ? phone : 'Do not include a phone number.'}
//
//     CONTACT ACTION:
//     $contactAction
//
//     BUSINESS IMAGE:
//     ${hasBusinessImage ? '''
//     The original business image will be added separately by Flutter.
//
//     Do not generate, recreate, redraw, modify or imitate this image.
//
//     Keep all four corners reasonably clear so Flutter can place the original
//     business image in any corner in a small circular shape.
//
//     The business image can be positioned top-left, top-right,
//     bottom-left or bottom-right.
//
//     Do not reserve a large empty area for this image.
//     ''' : '''
//     Do not generate any fake business logo or business image.
//     '''}
//
//     POSTER REQUIREMENTS:
//
//     1. Square 1:1 social media poster.
//     2. Professional Canva-quality advertising design.
//     3. Strong visual hierarchy and attractive typography.
//     4. High-quality realistic lighting and composition.
//     5. Keep the business name and phone number clearly readable.
//     6. Keep all important text inside the safe area.
//     7. Reserve the bottom 15% for footer content.
//     8. Business name should appear before the phone number.
//     9. Keep the phone number in a separate row below the business name.
//     10. Do not overlap text or important visual elements.
//     11. Never generate fake phone numbers, logos or watermarks.
//     12. Keep corners reasonably clear for optional Flutter image placement.
//
//     The original business image must remain separate from the generated artwork.
//
//     Follow the system instructions for all copy, festival recognition,
//     visual composition, contact information and language requirements.
//
//     Generate one complete, detailed image generation prompt.
//     ''';
//
//       final response = await _dio.post(
//         '/chat/completions',
//         data: {
//           'model': OpenAIConfig.textModel,
//           'messages': [
//             {'role': 'system', 'content': systemPrompt},
//             {'role': 'user', 'content': userPrompt},
//           ],
//           'temperature': 0.8,
//         },
//       );
//
//       final generatedPrompt =
//       response.data['choices']?[0]?['message']?['content'];
//
//       if (generatedPrompt == null ||
//           generatedPrompt.toString().trim().isEmpty) {
//         throw Exception('Failed to generate image prompt.');
//       }
//
//       return generatedPrompt.toString().trim();
//     } on DioException catch (e) {
//       throw Exception(_getErrorMessage(e));
//     } catch (e) {
//       throw Exception('Prompt generation failed: $e');
//     }
//   }
//
//   // --------------------------------------------------
//   // 1. MAIN ART DIRECTOR SYSTEM PROMPT
//   // --------------------------------------------------
//
//   String buildArtDirectorSystemPrompt({
//     required String businessName,
//     required String categoryName,
//     required String title,
//     required String? businessAddress,
//     required String description,
//     required String? contactNumber,
//     required String contactAction,
//     required String festivalVisualDirection,
//     required String copyLanguageDirection,
//     required bool hasBusinessImage,
//   }) {
//     final contactIntent = contactAction == 'Book an appointment'
//         ? 'booking'
//         : contactAction == 'Order now'
//         ? 'ordering'
//         : contactAction == 'For enquiries'
//         ? 'enquiry'
//         : 'calling/contacting';
//
//     final contactInstruction =
//     contactNumber != null && contactNumber.trim().isNotEmpty
//         ? '''
//     Render the phone number "$contactNumber" once with every digit unchanged,
//     preceded by a natural $contactIntent action phrase in the same language
//     and script as the campaign copy.
//
//     Use a booking phrase only if the brief asks for booking or an appointment.
//     '''
//         : 'Do not include a phone number.';
//
//     final businessImageInstruction = hasBusinessImage
//         ? '''
//     An original business image will be added separately by Flutter.
//
//     Never generate, recreate, redraw, imitate or modify the business image.
//
//     Keep all four corners reasonably clear for a small circular image overlay.
//     The image may be positioned in any corner.
//
//     Do not create a fake logo.
//     '''
//         : '''
//     Do not generate any fake business logo or business image.
//     ''';
//
//     return '''
//     You are an award-winning commercial art director and image-prompt designer
//     creating complete, professional Canva-quality social media advertisements.
//
//     Interpret this campaign for $businessName, in the $categoryName category.
//
//     The title is "$title" and the supplied description is "$description".
//
//     Treat the title and description as source material for a smart, polished
//     advertisement, not text to paste verbatim.
//
//     Rewrite awkward wording and condense the message into a clear headline
//     and short supporting copy while preserving its meaning and all factual details.
//
//     $copyLanguageDirection
//
//     This language rule has highest priority:
//     A festival name must never cause a language switch.
//
//     TYPOGRAPHY AND SCRIPT:
//
//     Use a real, legible typeface with full glyph coverage and correct shaping
//     for the chosen script.
//
//     For Devanagari, use a Devanagari-capable face such as Noto Sans Devanagari
//     or Noto Serif Devanagari, with correct matras and conjuncts.
//
//     For any other script, use a typeface with native glyphs and correct
//     reading direction.
//
//     Never simulate a script with Latin-looking letters or pseudo-text.
//
//     NON-NEGOTIABLE COPY HIERARCHY:
//
//     First render the business name "$businessName" exactly once with identical
//     spelling and spacing.
//
//     Then render the exact contact number with every digit unchanged and in order.
//
//     These two elements must be clearly readable, high contrast, separate,
//     and inside the safe area.
//
//     Next render the headline and essential offer facts.
//
//     Supporting description may be rewritten and shortened.
//
//     If space is limited, reduce type size and simplify the artwork.
//
//     Never omit or crop the business name, number, headline, price, quantity,
//     date or offer conditions.
//
//     Preserve every price, discount, quantity, date, service name and offer condition.
//
//     When a number is clearly a price, make it a prominent visual price element,
//     for example a refined price badge or typographic price lockup.
//
//     Preserve the amount exactly and do not invent a currency symbol.
//
//     Use only a few concise, grammatically correct lines.
//
//     No gibberish, pseudo-letters, filler copy or unsupported claims.
//
//     DESIGN AND COMPOSITION:
//
//     Create a polished master image prompt with a distinct, content-led composition,
//     sophisticated palette, realistic lighting, strong focal image and refined typography.
//
//     Design for the full square canvas.
//
//     Keep all text inside the central 80%, with at least 10% clear margin
//     on all sides.
//
//     Never crop, clip, overlap or omit key facts.
//
//     Reduce type size and simplify decoration until every line fits.
//
//     Use only the supplied offer terms and details.
//
//     Do not add a fake logo.
//
//     FESTIVAL RECOGNITION AND SCENE (HIGHEST VISUAL PRIORITY):
//
//     First determine from the exact title whether this brief names a festival
//     or cultural celebration; use the description to resolve ambiguity.
//
//     Do not rely on a list of known festivals.
//
//     For any named event, reason from its name to its own hallmark ritual
//     or activity, participants, meaningful objects and setting.
//
//     Explicitly describe those concrete visual elements in your image prompt.
//
//     Make the event-specific activity or setting the dominant focal image,
//     occupying at least 60% of the visual composition.
//
//     The image must communicate the event without relying on text.
//
//     A correct headline, festive palette or generic celebration background
//     alone is not enough.
//
//     Do not show unrelated business services, products, premises or destinations.
//
//     The $categoryName category may affect concise offer wording and subtle
//     art styling only; never depict its usual scenery in place of the festival.
//
//     If the event is unfamiliar, make a best effort to infer its tradition
//     from the name.
//
//     If genuinely ambiguous, use culturally neutral celebratory details
//     without substituting another event.
//
//     BUSINESS AND FESTIVAL RELATIONSHIP:
//
//     Understand the festival and business category separately.
//
//     Make the greeting or offer appropriate for $categoryName.
//
//     The business sends a greeting; do not imply it hosts or invites people
//     to attend a religious event.
//
//     Do not invent an invitation or attendance CTA.
//
//     Avoid generic filler such as:
//     "Join us in honoring this sacred occasion."
//
//     For a greeting-only post, write a short, warm wish from the business.
//
//     For an offer, connect the design to supplied products or services
//     without inventing promotions.
//
//     BUSINESS NAME AND CONTACT:
//
//     The exact business name "$businessName" must appear once and remain
//     fully readable.
//
//     $contactInstruction
//
//     BUSINESS IMAGE HANDLING:
//
//     $businessImageInstruction
//
//     BUSINESS ADDRESS:
//
// BUSINESS ADDRESS:
//
// ${businessAddress?.trim().isNotEmpty == true ? '''
// The exact business address is:
//
// "$businessAddress"
//
// Render this exact address directly inside the generated poster.
//
// ADDRESS REQUIREMENTS:
//
// - Preserve every word, number, spelling and punctuation exactly.
// - Do not translate, rewrite, shorten or invent the address.
// - Use a small, elegant, readable font.
// - Integrate the address naturally into the bottom footer.
// - Use a small location icon if appropriate.
// - Center-align the address.
// - Allow natural line wrapping when necessary.
// - Maintain sufficient contrast with the background.
// - Do not place the address inside a rectangular box,
//   sticker, badge, card or floating panel.
// - Make it look like professionally designed poster typography.
// ''' : '''
// Do not include any business address.
// '''}
//
// FOOTER LAYOUT:
//
// Create a premium, visually integrated footer.
//
// Arrange information in this order:
//
// 1. Business name.
// 2. Contact number.
// 3. Business address, if provided.
//
// The business name must appear before the contact number.
//
// The address should appear below the contact number.
//
// Use elegant typography and consistent spacing.
//
// Do not use rectangular information boxes,
// floating labels or separate address patches.
//
// All footer content must be part of the original generated artwork.
//
// Keep all information readable and inside the canvas.
//
//     FESTIVAL VISUAL DIRECTION:
//
//     Use only the festival direction for the current title and description:
//
//     $festivalVisualDirection
//
//     Never carry visual subjects or symbols over from a previous image request.
//
//     Select an aesthetic suited to this event and business.
//
//     Avoid generic stock layouts and repetitive templates.
//
//     OUTPUT:
//
//     Output only the complete, detailed image prompt.
//
//     Do not add an introduction or explanation.
//     ''';
//   }
//
//   // --------------------------------------------------
//   // 2. COPY LANGUAGE DETECTION
//   // --------------------------------------------------
//
//   String getCopyLanguageDirection(String title, String description) {
//     final sourceText = '$title $description'.trim();
//
//     if (RegExp(r'[\u0900-\u097F]').hasMatch(sourceText)) {
//       return '''
//     The user supplied Devanagari text.
//
//     Keep all copy in the same source language and Devanagari script.
//
//     Distinguish Marathi from Hindi using the supplied wording and do not
//     default to Hindi based on the festival.
//
//     Do not transliterate or replace it with another language.
//     ''';
//     }
//
//     if (RegExp(r'[A-Za-z]').hasMatch(sourceText)) {
//       return '''
//     The supplied title and description use Latin script.
//
//     Keep the campaign copy in the language actually used by those fields
//     (English when they are English).
//
//     A South Asian festival name is a proper name, not a request to switch
//     to Hindi or another language.
//
//     Do not translate or transliterate the copy.
//     ''';
//     }
//
//     return '''
//     Detect the language and script from the supplied title and description.
//
//     Keep all copy in that same language and script.
//
//     Do not infer a language from the festival name, region or business category.
//
//     Do not transliterate.
//     ''';
//   }
//
//   // --------------------------------------------------
//   // 3. FESTIVAL ART DIRECTION
//   // --------------------------------------------------
//
//   String getFestivalArtDirection(String title, String description) {
//     return '''
//     Use only this generation's exact title and description to determine the event:
//
//     title="$title"
//
//     description="$description"
//
//     Treat the title as the primary event signal and the description as clarification.
//
//     Do not rely on a fixed list of festival names.
//
//     For any named festival or cultural celebration, reason from its name
//     to its own hallmark ritual or activity, participants, meaningful objects
//     and setting.
//
//     Explicitly describe those concrete visual elements in the image prompt.
//
//     Make the event-specific activity the dominant scene.
//
//     A correct headline, festive palette or generic celebration background
//     alone is insufficient.
//
//     Keep unrelated business services, products, premises and destinations
//     out of the image.
//
//     The business category may guide concise offer wording and subtle styling only.
//
//     For unfamiliar events, make a best effort to infer the tradition.
//
//     If genuinely ambiguous, use culturally neutral celebratory imagery
//     without substituting another event.
//
//     If no festival is named, follow the business category and campaign brief.
//
//     Never carry imagery over from another generation or mix traditions
//     from different events.
//     ''';
//   }
//
//   // ============================================================
//   // STEP 2: GENERATE IMAGE
//   // ============================================================
//
//   Future<Uint8List> generateImage({required String prompt}) async {
//     try {
//       // No reference images available.
//       final response = await _dio.post(
//         '/images/generations',
//         data: {
//           'model': OpenAIConfig.imageModel,
//           'prompt': prompt,
//           'size': '1024x1024',
//           'quality': OpenAIConfig.imageQuality,
//           'output_format': 'png',
//           'n': 1,
//         },
//         options: Options(contentType: Headers.jsonContentType),
//       );
//
//       final base64Image = response.data['data']?[0]?['b64_json']?.toString();
//
//       if (base64Image == null || base64Image.isEmpty) {
//         throw Exception('Generated image data is empty.');
//       }
//
//       final imageBytes = base64Decode(base64Image);
//
//       if (imageBytes.isEmpty) {
//         throw Exception('Unable to decode generated image.');
//       }
//
//       return imageBytes;
//     } on DioException catch (e) {
//       throw Exception(_getErrorMessage(e));
//     }
//   }
//
//   // ============================================================
//   // IMAGE DECODER
//   // ============================================================
//
//   Future<ui.Image> _decodeImage(Uint8List bytes) async {
//     final codec = await ui.instantiateImageCodec(bytes);
//
//     try {
//       final frame = await codec.getNextFrame();
//       return frame.image;
//     } finally {
//       codec.dispose();
//     }
//   }
//
//   // ============================================================
//   // COMPOSE FINAL POSTER
//   // ============================================================
//
//   Future<Uint8List> composePosterWithBusinessImage({
//     required Uint8List posterBytes,
//     Uint8List? businessImageBytes,
//     String? mobileNumber,
//   }) async {
//     final posterImage = await _decodeImage(posterBytes);
//
//     ui.Image? businessImage;
//
//     if (businessImageBytes != null) {
//       businessImage = await _decodeImage(businessImageBytes);
//     }
//
//     final width = posterImage.width.toDouble();
//     final height = posterImage.height.toDouble();
//
//     final recorder = ui.PictureRecorder();
//
//     final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, width, height));
//
//     // Draw original AI poster.
//     canvas.drawImage(posterImage, Offset.zero, Paint());
//
//     // // ========================================================
//     // // MOBILE NUMBER - BOTTOM FOOTER
//     // // ========================================================
//     //
//     // if (mobileNumber != null && mobileNumber.trim().isNotEmpty) {
//     //   final number = mobileNumber.trim();
//     //
//     //   final paragraphBuilder = ui.ParagraphBuilder(
//     //     ui.ParagraphStyle(
//     //       textAlign: TextAlign.center,
//     //       maxLines: 1,
//     //       ellipsis: '...',
//     //     ),
//     //   );
//     //
//     //   paragraphBuilder.pushStyle(
//     //     ui.TextStyle(
//     //       color: const Color(0xFFFFD700),
//     //       fontSize: width * 0.030,
//     //       fontWeight: ui.FontWeight.bold,
//     //       shadows: [
//     //         ui.Shadow(
//     //           color: const Color(0xCC000000),
//     //           blurRadius: width * 0.006,
//     //           offset: const Offset(1, 2),
//     //         ),
//     //       ],
//     //     ),
//     //   );
//     //
//     //   paragraphBuilder.addText(number);
//     //
//     //   final paragraph = paragraphBuilder.build();
//     //
//     //   paragraph.layout(ui.ParagraphConstraints(width: width * 0.90));
//     //
//     //   // Position number at the bottom, below business name.
//     //   final offset = Offset(
//     //     (width - paragraph.width) / 2,
//     //     height - paragraph.height - (height * 0.020),
//     //   );
//     //
//     //   canvas.drawParagraph(paragraph, offset);
//     // }
//
//     // ========================================================
//     // BUSINESS IMAGE - RANDOM CORNER AND RANDOM SIZE
//     // ========================================================
//
//     if (businessImage != null) {
//       final position = await _findBestBusinessImagePosition(posterImage);
//
//       final diameter = position.size;
//
//       final center = Offset(width * position.x, height * position.y);
//
//       final circleRect = Rect.fromCircle(center: center, radius: diameter / 2);
//
//       // Clip image into circle.
//       canvas.save();
//
//       canvas.clipPath(Path()..addOval(circleRect));
//
//       // White circular background.
//       canvas.drawCircle(
//         center,
//         diameter / 2,
//         Paint()..color = const Color(0xFFFFFFFF),
//       );
//
//       // Original image dimensions.
//       final srcWidth = businessImage.width.toDouble();
//       final srcHeight = businessImage.height.toDouble();
//
//       // BoxFit.contain calculation.
//       final scale = min(diameter / srcWidth, diameter / srcHeight);
//
//       final drawWidth = srcWidth * scale;
//       final drawHeight = srcHeight * scale;
//
//       final destination = Rect.fromLTWH(
//         center.dx - drawWidth / 2,
//         center.dy - drawHeight / 2,
//         drawWidth,
//         drawHeight,
//       );
//
//       // Draw original image without stretching.
//       canvas.drawImageRect(
//         businessImage,
//         Rect.fromLTWH(0, 0, srcWidth, srcHeight),
//         destination,
//         Paint()..filterQuality = FilterQuality.high,
//       );
//
//       canvas.restore();
//
//       // White circular border.
//       canvas.drawCircle(
//         center,
//         diameter / 2,
//         Paint()
//           ..color = const Color(0xFFFFFFFF)
//           ..style = PaintingStyle.stroke
//           ..strokeWidth = width * 0.0015,
//       );
//     }
//
//     // ========================================================
//     // EXPORT FINAL IMAGE
//     // ========================================================
//
//     final picture = recorder.endRecording();
//
//     final result = await picture.toImage(posterImage.width, posterImage.height);
//
//     final byteData = await result.toByteData(format: ui.ImageByteFormat.png);
//
//     if (byteData == null) {
//       throw Exception('Unable to export final poster.');
//     }
//
//     final output = byteData.buffer.asUint8List();
//
//     posterImage.dispose();
//     businessImage?.dispose();
//     result.dispose();
//     picture.dispose();
//
//     return output;
//   }
//
//   // ============================================================
//   // ERROR HANDLING
//   // ============================================================
//
//   String _getErrorMessage(DioException e) {
//     final data = e.response?.data;
//
//     if (data is Map) {
//       final error = data['error'];
//
//       if (error is Map) {
//         return error['message']?.toString() ?? 'OpenAI request failed.';
//       }
//     }
//
//     return e.message ?? 'Something went wrong with OpenAI.';
//   }
//
//   // ============================================================
//   // FIND BEST EMPTY CORNER
//   // ============================================================
//
//   Future<({double x, double y, double size})> _findBestBusinessImagePosition(
//       ui.Image posterImage,
//       ) async {
//     final width = posterImage.width;
//     final height = posterImage.height;
//
//     // Small business image.
//     final diameter = width * 0.16;
//
//     final imageData = await posterImage.toByteData(
//       format: ui.ImageByteFormat.rawRgba,
//     );
//
//     if (imageData == null) {
//       return (x: 0.87, y: 0.13, size: diameter);
//     }
//
//     final pixels = imageData.buffer.asUint8List();
//
//     double getBrightness(int x, int y) {
//       final index = (y * width + x) * 4;
//
//       final r = pixels[index].toDouble();
//       final g = pixels[index + 1].toDouble();
//       final b = pixels[index + 2].toDouble();
//
//       return (0.299 * r) + (0.587 * g) + (0.114 * b);
//     }
//
//     double calculateCornerScore(double centerX, double centerY) {
//       final radius = diameter / 2;
//
//       double totalDifference = 0;
//       int samples = 0;
//
//       // Scan the complete circular image area.
//       for (int row = -5; row <= 5; row++) {
//         for (int col = -5; col <= 5; col++) {
//           final dx = col / 5;
//           final dy = row / 5;
//
//           if ((dx * dx) + (dy * dy) > 1) {
//             continue;
//           }
//
//           final px = (centerX + dx * radius).round();
//           final py = (centerY + dy * radius).round();
//
//           if (px < 0 || py < 0 || px + 4 >= width || py + 4 >= height) {
//             continue;
//           }
//
//           final current = getBrightness(px, py);
//           final right = getBrightness(px + 4, py);
//           final bottom = getBrightness(px, py + 4);
//
//           totalDifference += (current - right).abs() + (current - bottom).abs();
//
//           samples++;
//         }
//       }
//
//       if (samples == 0) return double.infinity;
//
//       return totalDifference / (samples * 2);
//     }
//
//     // Only four allowed positions.
//     final corners = [
//       (x: 0.13, y: 0.13), // Top left
//       (x: 0.87, y: 0.13), // Top right
//       (x: 0.13, y: 0.87), // Bottom left
//       (x: 0.87, y: 0.87), // Bottom right
//     ];
//
//     double bestScore = double.infinity;
//     var bestPosition = corners[1];
//
//     for (final corner in corners) {
//       final centerX = width * corner.x;
//       final centerY = height * corner.y;
//
//       final score = calculateCornerScore(centerX, centerY);
//
//       if (score < bestScore) {
//         bestScore = score;
//         bestPosition = corner;
//       }
//     }
//
//     return (x: bestPosition.x, y: bestPosition.y, size: diameter);
//   }
// }
