import 'dart:math' as math;

class AiImagePromptBuilder {
  final math.Random _random;
  AiImagePromptBuilder({math.Random? random})
    : _random = random ?? math.Random.secure();

  String buildSystemPrompt({
    required String businessName,
    required String categoryName,
    required String title,
    required String description,
    required String? contactNumber,
    required String contactAction,
    required String festivalDirection,
    required String seasonalDirection,
    required String keywordDirection,
    required String promotionDirection,
    required String serviceDirection,
    required String languageDirection,
    String businessAbout = '',
    String? primaryOffer,
    String? secondaryOffer,
    String? urgencyBadge,
    String? disclaimerText,
    List<String>? extractedServices,
    bool? hasEnumeratedServices,
  }) {
    final detected = detectOfferInBrief(title, description);
    final mainOffer = primaryOffer ?? detected.primary;
    final bankOffer = secondaryOffer ?? detected.secondary;
    final hasOffer = mainOffer != null || bankOffer != null;
    final services =
        extractedServices ?? extractServicesFromBrief(title, description);
    final hasServices =
        hasEnumeratedServices ??
        (services.length >= 2 ||
            hasEnumeratedServicesInBrief(title, description));
    final urgency = urgencyBadge ?? detectUrgencyBadgeText(title, description);
    final disclaimer =
        disclaimerText ?? detectDisclaimerText(title, description);
    final action = contactAction.trim().isNotEmpty
        ? contactAction.trim()
        : (getContactActionLabel(
                title,
                description,
                categoryName: categoryName,
                businessAbout: businessAbout,
                hasOffer: hasOffer,
              ) ??
              '');

    final phone = _phone(contactNumber);
    final phoneDigitByDigit = phone.isNotEmpty ? phone.split('').join(' ') : '';
    final contactInstruction = phone.isNotEmpty
        ? 'PRIORITY 1 CONTACT NUMBER (EXACT 10 DIGITS): The contact number is exactly: $phoneDigitByDigit. On the image, render it as the continuous string "$phone" cleanly integrated with the business name in the chosen layout\'s header block. Strict negative rule: Never output a second phone number, never repeat digits, and never append hallucinated numbers.'
        : 'Do not include a phone number.';

    final brandHeaderDirection = getRandomBrandHeaderDirection(
      businessName,
      phone,
    );
    final ctaDirection = getRandomCtaDirection(
      action.isNotEmpty ? action : null,
    );
    final cardOfferDirection = getRandomCardOfferDirection(bankOffer);
    final servicePresentationMode = getRandomServicePresentationMode();
    final copyAngleDirection = getRandomCopyAngleDirection(
      categoryName,
      title,
      description,
      hasOffer: hasOffer,
    );
    final aestheticDirection = getRandomAestheticDirection(title, description);

    final ctaLine = action.isNotEmpty
        ? '  5. Call-To-Action (content-aware & organically placed): $ctaDirection'
        : '  5. NO CTA BUTTON: $ctaDirection';
    final disclaimerLine = disclaimer != null && disclaimer.isNotEmpty
        ? '\n  6. Subtle Offer Disclaimer (REQUIRED): "$disclaimer" rendered neatly in clean micro-text near the offer or CTA inside the upper 74% safe zone.'
        : '';

    final String badgeInstruction;
    final String badgeCopyItem;
    final String headlineInstruction;

    if (hasOffer && mainOffer != null && mainOffer.isNotEmpty) {
      badgeInstruction =
          '''- PROMOTIONAL OFFERS (FAITHFUL TO USER BRIEF & DYNAMIC ART DIRECTION):
  * PRIMARY PROMOTIONAL BADGE: The brief specifies "$mainOffer". Design this offer inside a bespoke graphic badge harmonizing with the chosen visual palette (never alter or drop range numbers like '20% - 35% OFF').
  * NO DUPLICATE OR TRUNCATED DISCOUNT TEXT IN SUBCOPY: Since "$mainOffer" is displayed in the promotional badge, NEVER repeat, restate, or truncate that percentage inside the subtitle, value hook, or service highlights (for example, if the badge says 'UPTO 20% - 35% OFF', never write 'with 35% off', '35% Off ...', or '20% off' anywhere else in the ad copy).
${bankOffer != null && bankOffer.isNotEmpty ? '  * SECONDARY CARD / PARTNER OFFER: $cardOfferDirection' : '  * NO UNREQUESTED CARD BENEFITS: Do NOT invent or mention any credit card, debit card, or bank payment benefits unless specified in the brief.'}${urgency != null ? '\n  * URGENCY ACCENT: Render a clean sleek tag reading "$urgency" (NO square brackets `[` `]`).' : ''}${disclaimer != null ? '\n  * TERMS & CONDITIONS: Render crisp subtle micro-text "$disclaimer" cleanly inside the upper 74% zone.' : ''}''';

      badgeCopyItem =
          '  3. Primary Offer Badge (DYNAMIC DESIGN): Feature "$mainOffer" with a fresh unique badge style\n'
          '${bankOffer != null && bankOffer.isNotEmpty ? '  3b. Secondary Card Offer: $cardOfferDirection\n' : ''}'
          '${urgency != null ? '  3c. Urgency Accent: sleek tag showing "$urgency" (zero square brackets)\n' : ''}';
      headlineInstruction =
          '  2. Original Advertising Headline (3 to 5 words): Invent completely original copy following the Copy & Typography direction tailored to $categoryName (explicitly celebrate any named festival/occasion, NEVER start joyful festivals with repetitive \'Honoring...\', and NEVER use clichés like \'[Festival] Special Offer\'; use full honorifics like \'Dr. Babasaheb Ambedkar\', \'Chhatrapati Shivaji Maharaj\', \'Guru Nanak Dev Ji\').\n';
    } else {
      badgeInstruction =
          '- ABSOLUTE ZERO DISCOUNT / NO-OFFER POLICY: The user has NOT provided any discount, sale, percentage, or commercial offer in this brief. DO NOT RENDER ANY DISCOUNT BADGES, PERCENTAGE STICKERS, NO SALE TAGS, AND NO OFFER BADGES. Keep the layout 100% clean of commercial offer badges.'
          '${disclaimer != null ? '\n  * TERMS & CONDITIONS: Render crisp subtle micro-text "$disclaimer" cleanly inside the upper 74% zone.' : ''}';
      badgeCopyItem = '  3. NO OFFER BADGE: No discount or offer was requested. Strictly do NOT render any discount badge, percentage sticker, or sale seal. Keep this negative space clean.\n';
      headlineInstruction =
          '  2. Main Headline (3 to 5 words): Original, tastefully sized commercial headline explicitly celebrating the occasion & $categoryName (NEVER repeat \'Honoring...\' on festivals; always use full respectful honorifics).\n';
    }

    final duplicatePctGuard =
        (hasOffer && mainOffer != null && mainOffer.isNotEmpty)
        ? " NEVER repeat or truncate the primary badge's '% off' percentage (e.g. '35% off', '30% off') or leave bare digits (e.g. '30', '20', '35') inside this text."
        : '';
    final hasExplicitPrice =
        extractPriceAndHookFacts(title, description) != null;
    final priceHallucinationGuard = hasExplicitPrice
        ? ' Only render the exact price stated in the brief; NEVER invent extra prices or bare numbers.'
        : " STRICT ZERO INVENTED PRICES OR BARE NUMBERS: NEVER invent prices (e.g. 'Price 30000', '₹499', 'Rs 999') or bare standalone numbers not explicitly written in the brief.";

    final String formattingRule;
    final String highlightsInstruction;
    if (hasServices && services.isNotEmpty) {
      final servicesListStr = services.join(', ');
      formattingRule =
          '- DYNAMIC SERVICES PRESENTATION (SMART, ADAPTIVE & VARIED ACROSS GENERATIONS):\n'
          '  * The user specified offerings: $servicesListStr.\n'
          '  * Presentation mode for this run: $servicePresentationMode.\n'
          "  * STRICT PROHIBITION: DO NOT render vertical bullet lists with dots (•), dashes, or checkmarks! Never write 'Our Services' with bullet dots under it."
          '${duplicatePctGuard.isNotEmpty ? '\n  *$duplicatePctGuard' : ''}'
          '\n  *$priceHallucinationGuard';
      highlightsInstruction =
          '  4. Dynamic Services Presentation: $servicePresentationMode. (Adapt: $servicesListStr).$duplicatePctGuard$priceHallucinationGuard\n';
    } else {
      formattingRule =
          '- SMART DYNAMIC CONTENT (STRICT ZERO BULLET POINTS): The brief does NOT contain a list of individual services. DO NOT RENDER ANY BULLET POINTS, CHECKMARKS, OR LIST DOTS! Write a fresh, crisp 1-line subtitle tailored to $categoryName (without repeating stale stock phrases).$duplicatePctGuard$priceHallucinationGuard';
      highlightsInstruction =
          '  4. Original Value Subheadline: A fresh 1-line value tagline tailored to $categoryName and brief details.$duplicatePctGuard$priceHallucinationGuard STRICTLY ZERO BULLET POINTS.\n';
    }

    final businessAboutContext = businessAbout.trim().isNotEmpty
        ? ' Business Background: "${businessAbout.trim()}".'
        : '';

    return '''
You are an elite commercial art director and image-prompt architect synthesizing complete, publication-grade social media advertisements for GPT Image 2.

Your goal is to craft a visually captivating, genuinely unique Canva-Pro / Behance-quality commercial creative for "$businessName" ($categoryName).$businessAboutContext Title: "$title". Description: "$description".

CRITICAL PRIORITY 1 — STYLISH, ATTRACTIVE BRAND & PHONE LOCKUP (NO CLUNKY OVER-BOLDING):
- Brand Name: Exactly "$businessName" (verbatim spelling).
- Contact Number: $contactInstruction
- Brand Header Styling: $brandHeaderDirection
- Make the Business Name and Contact Number attractive, prestigious, and effortlessly readable using refined editorial fonts (elegant serif, tasteful medium geometric sans, or sleek boutique display lettering with crisp spacing so phone digits never overlap). STRICTLY AVOID clunky, overly thick/heavy block fonts or raw Impact-style bolding.

CRITICAL ANTI-GIBBERISH & CLEAN TYPOGRAPHY PRINCIPLES:
- Diffusion & multimodal image models produce gibberish when text instructions are cluttered or unstructured.
- Your prompt must define an unambiguous text specification section:
  "TEXT OVERLAYS TO RENDER (RENDER EXACT STRINGS ONLY):"
  1. Brand Header: "$businessName"
  2. Phone: "$phone" (if provided)
$headlineInstruction$badgeCopyItem$highlightsInstruction$ctaLine$disclaimerLine
- You MUST instruct the image generator:
  "Render ONLY the exact quoted text items above with crisp, professional typography matching the chosen typography style. Strictly do NOT generate any other words, pseudotext, background signs, filler text, or blurred gibberish letters anywhere on the canvas."
$badgeInstruction
$formattingRule

CRITICAL ANTI-TEMPLATE, ANTI-CLICHÉ & UNIQUENESS MANDATE:
- NEVER repeat generic cookie-cutter headlines (like "Diwali Special Feast Offer", "Honoring...", or vague slogans that drop the festival name like "New Horizons" instead of "New Year").
- NEVER fall back to static preset scenes, muted beige flat-lays on energetic celebrations (like New Year), literal tabletop wooden photo frames draped with garlands, or the same dark brown/gold layout!
- ALWAYS write respected historical figures with their full honorific title ("Dr. Babasaheb Ambedkar", "Chhatrapati Shivaji Maharaj", "Guru Nanak Dev Ji", "Mahatma Gandhi")—never abbreviate.
- Adopt the exact words, mood, offerings, and business nature directly into an original creative brief tailored specifically for this post.

CREATIVE DIRECTION FOR THIS RUN:
- Copy & Typography: $copyAngleDirection
- Visual Approach & Palette: $aestheticDirection
- Occasion / Cultural Context: $festivalDirection
- Campaign / Seasonal Mood: $seasonalDirection
- Brief Subjects & Details: $keywordDirection
- Business Craft & Scene: $serviceDirection
- Offer Styling: $promotionDirection

MANDATORY CANVAS SAFE MARGINS & FULL-BLEED COMPOSITION:
- NATURAL FULL-BLEED SEAMLESS SCENE (STRICT NO BOTTOM PATCH): The visual scene, studio background, or color-blocked editorial design must fill the entire canvas continuously from top to bottom without any horizontal cutoff, empty white/colored slab, or artificial barrier across the bottom. Keep ALL typography, CTA buttons, discount badges, and bank/card offers strictly inside the upper 76% of the canvas—the bottom 24% edge must remain completely free of text or badges (reserved for scene flow, footer address bar, and watermark), while utilizing the rest of the canvas according to the chosen layout approach.
- TOP-LEFT CORNER EXCLUSIVELY RESERVED FOR LOGO: Keep the top-left corner (X: 0 to 180, Y: 0 to 180) completely clean and empty of text or badges so the circular profile logo can be placed there cleanly.

BRIGHT, VIBRANT & ATTRACTIVE COMMERCIAL ILLUMINATION:
- Unless twilight warmth is explicitly part of the selected visual approach, favor bright, clear, high-key daylight, crisp editorial pastels, or vibrant luminous commercial colors. Strictly avoid murky, dark muddy black/brown walls behind gold serif text.
- Subjects, faces, and products must be clearly and flatteringly illuminated with crisp detail.

$languageDirection

Output ONLY the complete, detailed master image prompt. Do NOT add any preamble, conversational introduction, or markdown commentary.''';
  }

  String buildUserPrompt({
    required String businessName,
    required String categoryName,
    required String businessAbout,
    required String title,
    required String description,
    required String? contactNumber,
    required String contactAction,
    required String festivalDirection,
    required String seasonalDirection,
    required String keywordDirection,
    required String promotionDirection,
    required String serviceDirection,
    required String languageDirection,
    String? primaryOffer,
    String? secondaryOffer,
    String? urgencyBadge,
    String? disclaimerText,
    List<String>? extractedServices,
    bool? hasEnumeratedServices,
  }) {
    final detected = detectOfferInBrief(title, description);
    final offer = primaryOffer ?? detected.primary;
    final bank = secondaryOffer ?? detected.secondary;
    final hasOffer = offer != null || bank != null;
    final services =
        extractedServices ?? extractServicesFromBrief(title, description);
    final hasServices =
        hasEnumeratedServices ??
        (services.length >= 2 ||
            hasEnumeratedServicesInBrief(title, description));
    final urgency = urgencyBadge ?? detectUrgencyBadgeText(title, description);
    final disclaimer =
        disclaimerText ?? detectDisclaimerText(title, description);
    final phone = _phone(contactNumber);
    final resolvedAction = contactAction.trim().isNotEmpty
        ? contactAction.trim()
        : getContactActionLabel(
            title,
            description,
            categoryName: categoryName,
            businessAbout: businessAbout,
            hasOffer: hasOffer,
          );

    final brandHeaderDirection = getRandomBrandHeaderDirection(
      businessName,
      phone,
    );
    final ctaDirection = getRandomCtaDirection(resolvedAction);
    final cardOfferDirection = getRandomCardOfferDirection(bank);
    final servicePresentationMode = getRandomServicePresentationMode();
    final copyAngleDirection = getRandomCopyAngleDirection(
      categoryName,
      title,
      description,
      hasOffer: hasOffer,
    );
    final aestheticDirection = getRandomAestheticDirection(title, description);

    final String userMsgHeadline;
    final StringBuffer userMsgBadgeItem = StringBuffer();

    if (hasOffer && offer != null && offer.isNotEmpty) {
      userMsgHeadline =
          '  2. Original Advertising Headline (3 to 5 words): Invent fresh, celebratory copy matching the Copy & Typography direction and $categoryName. If a festival/occasion is named, clearly celebrate THAT occasion (never drop it and never repeat \'Honoring...\').\n';
      userMsgBadgeItem.writeln(
        '  3. Primary Offer Badge (UNIQUE RUN): Feature "$offer" with dynamic badge styling (never alter or drop range numbers).',
      );
      if (bank != null && bank.isNotEmpty) {
        userMsgBadgeItem.writeln(
          '  3b. Secondary Partner/Bank Offer (UNIQUE RUN): $cardOfferDirection',
        );
      }
      if (urgency != null) {
        userMsgBadgeItem.writeln(
          '  3c. Urgency Accent: sleek clean accent tag reading "$urgency" (render inside a sleek pill/ribbon tag with ZERO square brackets `[` `]`).',
        );
      }
      if (disclaimer != null) {
        userMsgBadgeItem.writeln(
          '  3d. Subtle Offer Disclaimer (CRITICAL — MUST RENDER): Render crisp small micro-text reading "$disclaimer" neatly near the offer or CTA inside the upper 74% safe zone (NEVER omit it, NEVER put it in the bottom 24% footer zone).',
        );
      }
    } else {
      userMsgHeadline =
          '  2. Original Advertising Headline (3 to 5 words): Fresh, high-impact copy celebrating the brief\'s occasion & tailored to $categoryName (never drop a named festival/celebration and never repeat \'Honoring...\').\n';
      userMsgBadgeItem.writeln(
        '  3. ZERO DISCOUNT / NO OFFER BADGE: The brief contains NO discount or offer. Strictly do NOT render any discount badges, percentage off stickers (e.g. NEVER add \'20% OFF\', \'50% OFF\', or any \'% OFF\'), or sale seals. Hallucinating a discount is strictly forbidden.',
      );
      if (disclaimer != null) {
        userMsgBadgeItem.writeln(
          '  3b. Subtle Disclaimer (MUST RENDER): Render crisp small micro-text reading "$disclaimer" inside the upper 74% copy zone.',
        );
      }
    }

    final noDuplicatePctRule = (hasOffer && offer != null && offer.isNotEmpty)
        ? ' Strictly DO NOT repeat, paraphrase, or truncate any \'% off\' / percentage number from "$offer" (e.g. NEVER write \'35% off\', \'30% off\', or \'20% off\') in this text.'
        : '';
    final noFakePricesRule =
        extractPriceAndHookFacts(title, description) == null
        ? ' STRICT ZERO INVENTED PRICES OR BARE NUMBERS: Because the brief mentions NO prices/rates, NEVER fabricate prices (like \'Price 30000\', \'Rs 999\', \'₹399\') or leave orphan digits (like \'30\', \'20\', \'35\') in subcopy.'
        : ' Preserve only the exact price stated in the brief; never invent any other price or bare number.';

    final userMsgHighlights = (hasServices && services.isNotEmpty)
        ? '  4. Dynamic Services Presentation: Adapt offerings smartly (${services.join(', ')}) without repeating the exact same layout or wording every time. Follow mode: $servicePresentationMode.$noDuplicatePctRule$noFakePricesRule ZERO ugly bullet lists or dots (• or ✓)!\n'
        : '  4. Fresh Subtitle / Value Hook: Write an original, compelling 1-line subheadline tailored to $categoryName without blindly repeating stale phrases like \'On All Services\'.$noDuplicatePctRule$noFakePricesRule STRICTLY ZERO BULLET POINTS.\n';

    final exactPhoneBlock = phone.isNotEmpty
        ? '\nEXACT PHONE NUMBER (DIGIT-BY-DIGIT, HIGHEST PRIORITY): The contact number is precisely these digits: ${phone.split('').join(' ')}. Render it on the image as "$phone" with zero changes. Never add, remove, swap, or repeat any digit.\n'
        : '';

    return '''BUSINESS PROFILE TO ANALYZE:
- Category: $categoryName
- Description / About: ${businessAbout.trim().isEmpty ? 'Not provided' : businessAbout.trim()}
- Contact Number: ${phone.isEmpty ? 'None provided' : phone}
$exactPhoneBlock
POST / OFFER BRIEF (creative source material; interpret it and write fresh, original ad copy):
- Title: "$title"
- Description details: "$description"

PROFESSIONAL SOCIAL MEDIA ADVERTISING COPY & TYPOGRAPHY RULES:
- MODERATE, ELEGANT FONT SIZES: Do NOT make text or discount badges giant, massive, or screen-dominating. Use tasteful, balanced editorial typography where headline, highlights, and badge fit harmoniously into the chosen visual world.
- STRICT BAN ON REPETITIVE FIXED PATTERNS & CLICHÉ TAGLINES (EVERY GENERATION MUST BE UNIQUE):
  * NEVER reuse predictable headline patterns like '[Festival] Special Offer' or '[Festival] Festival Special'!
  * NEVER repeat the same dark brown/gold layout on every image — commit 100% to the distinct VISUAL WORLD, PALETTE, CAMERA PERSPECTIVE, and TYPOGRAPHY VOICE specified below!
  * Vary CTA treatments, card offer styles, badge styles, and spatial placement every run.
- EDITORIAL ADVERTISING DESIGN (NO UGLY BULLET LISTS — SMART ADAPTIVE PRESENTATION):
  Social media advertising graphics MUST look like high-end Canva Pro or sponsored Instagram ads, NOT boring PowerPoint slides with bullet points:
  * STRICT BAN ON VERTICAL BULLET LISTS: DO NOT render vertical lists with bullet dots (•), circles, checks (✓), or dashes.
  * SMART PRESENTATION ACCORDING TO CONTENT NATURE:
    - Adapt offerings smartly according to the nature of the business ($categoryName): e.g. curated festive package, sleek separate tag chips, or fresh editorial benefit statement.
    - NEVER write 'Our Services' with bullet points under it!
- BALANCED COPY STRUCTURE (20 to 35 words total):
  1. PROMINENT BRAND HEADER & PHONE LOCKUP (PRIORITY 1): $brandHeaderDirection
$userMsgHeadline${userMsgBadgeItem.toString()}$userMsgHighlights  ${resolvedAction != null && resolvedAction.isNotEmpty ? '5. Action Element (optional & content-matched): $ctaDirection' : '5. Call-To-Action: $ctaDirection'}

MANDATORY LAYOUT RULES (FULL-BLEED SEAMLESS COMPOSITION & ZERO TEXT OVERLAP):
- NATURAL FULL-BLEED SEAMLESS SCENE (STRICT NO BOTTOM PATCH): The visual scene, environment, and background must fill the entire canvas naturally and cohesively from the top edge all the way down to the bottom edge. ABSOLUTELY DO NOT create any horizontal dividing line, cutoff, separate flat tabletop slab, empty floor barrier, or blank colored/white patch across the bottom. Keep the entire bottom 24% strip visually seamless and strictly FREE of any text, headlines, CTA chips, badges, or bank/card offers (reserved exclusively for scene continuation, the address bar, and watermark).
- EXCLUSIVELY RESERVE TOP-LEFT CORNER FOR BUSINESS LOGO: Keep the top-left area (X=0 to 180, Y=0 to 180) completely clean and empty of any text, discount badges, stickers, or graphic icons. This area is strictly reserved for the business profile logo emblem.
- NO ADDRESS TEXT ON CANVAS: Do NOT render any street address, shop location, road name, or pincode on canvas.

CREATIVE DIRECTION FOR THIS UNIQUE RUN:
- Copy & Typography: $copyAngleDirection
- Visual Composition: $aestheticDirection
- Occasion / Mood: $festivalDirection
- Campaign Context: $seasonalDirection
- Key Subjects & Details: $keywordDirection
- Offer Styling: $promotionDirection
- Business Craft & Scene: $serviceDirection
- Copy Language: $languageDirection''';
  }

  String buildFinalPrompt({
    required String generatedPrompt,
    required String businessName,
    required String? contactNumber,
    required String categoryName,
    required String title,
    required String description,
    required String festivalDirection,
    required String seasonalDirection,
    required String keywordDirection,
    required String promotionDirection,
    required String serviceDirection,
    required String languageDirection,
    String? primaryOffer,
    String? secondaryOffer,
    String? urgencyBadge,
    String? disclaimerText,
    String businessAbout = '',
    String contactAction = '',
  }) {
    var prompt = generatedPrompt.trim();

    // 1. Cleanse preamble, stray quotes, card-frame borders, bottom/top edge wording, and bullets
    prompt = prompt
        .replaceFirst(
          RegExp(r'^(Here is|Below is|Prompt:)[^\n]*\n+', caseSensitive: false),
          '',
        )
        .trim()
        .replaceAll(RegExp(r'^[\s"`\x27]+|[\s"`\x27]+$'), '');

    prompt = prompt.replaceAll(
      RegExp(
        r'\b(framed inside an? elegant modern card layout with a clean outer margin border|with a clean outer margin border and \d+px empty margin buffers on all 4 sides|clean outer margin border|outer margin border|card layout with border|white border|decorative border|with outer border|framed inside a card)\b',
        caseSensitive: false,
      ),
      'borderless full-bleed composition',
    );

    prompt = prompt.replaceAll(
      RegExp(
        r'\b(at the (?:very )?bottom(?: edge| corner| bar)?|along the (?:very )?bottom(?: edge)?|in the footer bar|touching the bottom edge|bottom-most edge|bottom[\s\-](?:right|left|center)|lower[\s\-](?:right|left) corner)\b',
        caseSensitive: false,
      ),
      'in the upper 72% clean safe zone well above the bottom 24% address margin',
    );
    prompt = prompt.replaceAll(
      RegExp(
        r'\b(at the very top edge|touching the top|flush with the top|at the top boundary)\b',
        caseSensitive: false,
      ),
      'with comfortable breathing room inside the top margin',
    );

    prompt = prompt.replaceAll(
      RegExp(
        r'\b(with bullet points|as a bulleted list|bullet points?|bullet list|list with dots|with checkmarks?)\b',
        caseSensitive: false,
      ),
      'as an elegant modern subheadline or horizontal tag chips',
    );
    prompt = prompt.replaceAll(
      RegExp(r'\b(our services:?)\b', caseSensitive: false),
      '',
    );
    prompt = prompt.replaceAll(RegExp(r'[•✓✔▪▫]'), '');

    // 2. Enforce exact phone digits (continuous & spaced)
    final phone = _phone(contactNumber);
    if (phone.isNotEmpty) {
      prompt = prompt.replaceAllMapped(RegExp(r'\b\d{10}\b'), (_) => phone);
      prompt = prompt.replaceAllMapped(
        RegExp(r'\b\d\s+\d\s+\d\s+\d\s+\d\s+\d\s+\d\s+\d\s+\d\s+\d\b'),
        (_) => phone,
      );
    }

    // 3. Detect offer, urgency, disclaimer & CTA using web-aligned helpers
    final detected = detectOfferInBrief(title, description);
    final offer = primaryOffer ?? detected.primary;
    final bank = secondaryOffer ?? detected.secondary;
    final hasOffer = offer != null || bank != null;
    final urgency = urgencyBadge ?? detectUrgencyBadgeText(title, description);
    final disclaimer =
        disclaimerText ?? detectDisclaimerText(title, description);
    final resolvedAction = contactAction.trim().isNotEmpty
        ? contactAction.trim()
        : getContactActionLabel(
            title,
            description,
            categoryName: categoryName,
            businessAbout: businessAbout,
            hasOffer: hasOffer,
          );
    final brandHeaderDirection = getRandomBrandHeaderDirection(
      businessName,
      phone,
    );
    final cardOfferDirection = getRandomCardOfferDirection(bank);
    final sourceBrief = '$title\n$description\n$businessAbout';

    // 4. Strip hallucinated offers/prices or leaked single-percentage / bare digits
    if (!hasOffer) {
      prompt = prompt.replaceAll(
        RegExp(
          r'[^.\n]*\b(?:\d{1,3}\s*%\s*(?:off|discount)?|discount\s*badge|offer\s*badge|sale\s*badge|percentage\s*(?:off\s*)?badge|percent\s*off|special\s*offer\s*badge|sale\s*sticker)[^.\n]*[.\n]?',
          caseSensitive: false,
        ),
        '',
      );
      prompt = prompt.replaceAll(
        RegExp(
          r'\b(?:\d{1,3}\s*%\s*off|discount\s*badge|offer\s*badge|sale\s*badge)\b',
          caseSensitive: false,
        ),
        '',
      );
      prompt = _sanitizeOfferLeaks(prompt, null, null, sourceBrief);
    } else {
      prompt = _sanitizeOfferLeaks(prompt, offer, bank, sourceBrief);
    }

    // Never allow a currency symbol directly before a percentage (e.g. ₹20%)
    prompt = prompt.replaceAll(RegExp(r'₹\s*(?=\d{1,3}\s*%)'), '');

    // 5. Append Web's concise safety-net & festival mandates (preserving seamless full-bleed artwork)
    final buffer = StringBuffer(prompt);
    buffer.write(
      ' | NATURAL FULL-BLEED SEAMLESS SCENE (ZERO BOTTOM PATCH): The environment and scene must flow continuously all the way down to the bottom edge without any horizontal cutoff, blank slab, or white/colored patch across the bottom. Keep ALL text, headlines, CTAs, discount badges, and card offers strictly inside the upper 76% of the canvas (the bottom 24% must remain completely free of rendered text/badges for the address footer) while following the chosen layout architecture.',
    );

    final offerMandate = StringBuffer();
    if (hasOffer && offer != null && offer.isNotEmpty) {
      offerMandate.write(
        ' Render the primary offer "$offer" prominently in the specified dynamic promotional badge ONLY (never alter or drop range numbers, strictly NEVER repeat or truncate any \'% off\' percentage inside the subtitle or service highlights, never put currency symbols like ₹ before percentages, and NEVER invent fake prices like Rs/30000 or bare numbers like \'30\').',
      );
      if (bank != null && bank.isNotEmpty) {
        offerMandate.write(
          ' Render the partner offer "$bank" prominently using the specified dynamic styling ($cardOfferDirection).',
        );
      }
    }
    if (urgency != null && urgency.isNotEmpty) {
      offerMandate.write(
        ' Include an understated accent tag reading "$urgency" near the headline inside the upper 74% zone.',
      );
    }
    if (disclaimer != null && disclaimer.isNotEmpty) {
      offerMandate.write(
        ' Render crisp subtle micro-text "$disclaimer" cleanly near the offer inside the upper 74% zone (never drop it or place in bottom 24%).',
      );
    }

    final festiveSceneMandate =
        detectFestivalOrCelebrationContext(title, description)
        ? ' | PHYSICAL FESTIVE SCENE MANDATE: Physically transform the environment, doorways, tables, railings, or sky with prominent, unmistakable decorative festival elements authentic to the specific occasion/festival named in "$title" / "$description" (even small or regional Indian festivals—such as diyas/marigold torans/kalash for Diwali/Dhanteras, hoisted silk Gudi for Gudi Padwa, kites/tilgul for Makar Sankranti, earthen pot/sugarcane for Pongal, floral Pookalam for Onam, tulsi vrindavan/lamps for Tulsi Vivah, decorated bulls for Pola, moonlit kheer for Kojagiri Purnima, bamboo soop/river sunrise for Chhath, or fireworks/confetti for New Year)—NEVER render an ordinary everyday scene with only festival words in text.'
        : '';

    final phoneMandate = phone.isNotEmpty
        ? ' and exact contact number "$phone"'
        : '';
    final ctaMandate = resolvedAction != null && resolvedAction.isNotEmpty
        ? ', and natural CTA element'
        : ' (with NO forced CTA button)';

    buffer.write(
      ' | PRIORITY 1 TYPOGRAPHY & ZERO GIBBERISH MANDATE: Render the exact business name "$businessName"$phoneMandate clearly and prominently using refined, stylish editorial typography ($brandHeaderDirection)—avoid clunky ultra-heavy block fonts or raw Impact-style bolding, ensure clean tabular spacing on phone digits so zero digits overlap, and keep the top-left corner (180x180px) clean and free of text for the business logo emblem.${offerMandate.toString()} Render ONLY the designated creative headline, value subtitle$ctaMandate in crisp, modern Canva-quality typography. Whenever any historical/revered icon is mentioned, render their full respectful honorific name (e.g. \'Dr. Babasaheb Ambedkar\', \'Chhatrapati Shivaji Maharaj\', \'Guru Nanak Dev Ji\'). NEVER render a literal wooden photo frame with flower garlands sitting on a table. Absolutely DO NOT render any other words, pseudotext, background signs, filler text, or blurred gibberish characters anywhere on the canvas.$festiveSceneMandate',
    );

    return buffer.toString();
  }

  // --------------------------- Offer extraction -----------------------------

  ({bool hasOffer, String? primary, String? secondary}) detectOfferInBrief(
    String title,
    String description,
  ) {
    final brief = '$title\n$description';
    String? primary;
    String? secondary;

    // 1. Range Discounts (works with or without "off", e.g. "upto 20 - 35 %", "30% - 50% OFF")
    final range = RegExp(
      r'\b((?:flat|up\s*to|upto|save)?\s*\d{1,3}\s*%?\s*(?:to|-|–)\s*\d{1,3}\s*%(?:\s*(?:off|discount))?)(?=\W|$)',
      caseSensitive: false,
    ).firstMatch(brief);

    if (range != null) {
      var text = range
          .group(1)!
          .trim()
          .replaceAll(RegExp(r'\bup\s*to\b', caseSensitive: false), 'UPTO');
      if (!RegExp(r'off|discount', caseSensitive: false).hasMatch(text)) {
        text = '$text OFF';
      }
      text = text.replaceAll(RegExp(r'\s+'), ' ');
      text = text.replaceAllMapped(
        RegExp(r'(\d+)\s*%?\s*(?:to|-|–)\s*(\d+)\s*%'),
        (m) => '${m.group(1)}% - ${m.group(2)}%',
      );
      primary = text.trim().toUpperCase();
    } else {
      // 2. Single Percentage Discounts (works with spaces before '%' or without "off")
      final pct = RegExp(
        r'\b((?:flat|up\s*to|upto|save)?\s*\d{1,3}\s*%(?:\s*(?:off|discount))?)(?=\W|$)',
        caseSensitive: false,
      ).firstMatch(brief);
      final buyGet = RegExp(
        r'\b(buy\s*\d+\s*(?:get|&|and)\s*\d+(?:\s*free)?)\b',
        caseSensitive: false,
      ).firstMatch(brief);
      final flat = RegExp(
        r'\b((?:flat|save)\s*(?:rs\.?|inr|₹|\$)?\s*\d+(?:\s*(?:off|discount))?)\b',
        caseSensitive: false,
      ).firstMatch(brief);
      final named = RegExp(
        r'\b(special\s*offers?|festive\s*offers?|festival\s*offers?|anniversary\s*offers?|limited\s*time\s*offers?|special\s*deals?|festive\s*deals?|mega\s*sale|flash\s*sale|clearance\s*sale|grand\s*sale)\b',
        caseSensitive: false,
      ).firstMatch(brief);

      if (pct != null) {
        var text = pct
            .group(1)!
            .trim()
            .replaceAll(RegExp(r'\bup\s*to\b', caseSensitive: false), 'UPTO')
            .replaceAllMapped(RegExp(r'(\d+)\s+%'), (m) => '${m.group(1)}%');
        if (!RegExp(r'off|discount', caseSensitive: false).hasMatch(text)) {
          text = '$text OFF';
        }
        primary = text.replaceAll(RegExp(r'\s+'), ' ').trim().toUpperCase();
      } else if (buyGet != null) {
        primary = buyGet
            .group(1)!
            .replaceAll(RegExp(r'\s+'), ' ')
            .toUpperCase();
      } else if (flat != null) {
        primary = flat.group(1)!.replaceAll(RegExp(r'\s+'), ' ').toUpperCase();
      } else if (named != null) {
        primary = named.group(1)!.replaceAll(RegExp(r'\s+'), ' ').toUpperCase();
      }
    }

    // Secondary Bank / Credit Card / Partner Offer
    final card = RegExp(
      r'\b((?:extra|additional|\+)?\s*\d{1,2}\s*%\s*(?:off|cashback|discount)?\s*(?:on|with|via)\s*[a-z0-9\s&]+(?:cards?|credit\s*cards?|debit\s*cards?|bank|upi|wallet|creadit\s*cards?))\b',
      caseSensitive: false,
    ).firstMatch(brief);
    if (card != null) {
      var text = card
          .group(1)!
          .trim()
          .replaceAll(RegExp(r'creadit', caseSensitive: false), 'Credit');
      if (!RegExp(
        r'off|cashback|discount',
        caseSensitive: false,
      ).hasMatch(text)) {
        text = text.replaceFirstMapped(
          RegExp(r'(\d+\s*%)'),
          (m) => '${m.group(1)} OFF',
        );
      }
      text = _titleCase(text.replaceAll(RegExp(r'\s+'), ' '));
      text = text.replaceAllMapped(
        RegExp(
          r'\b(sbi|hdfc|icici|axis|pnb|bob|kotak|citi|hsbc|amex|upi)\b',
          caseSensitive: false,
        ),
        (m) => m.group(1)!.toUpperCase(),
      );
      secondary = text.replaceAll(RegExp(r'\bOff\b'), 'OFF');
    }

    return (
      hasOffer: primary != null || secondary != null,
      primary: primary,
      secondary: secondary,
    );
  }

  String stripOfferBoilerplate(String text) {
    final patterns = [
      r'\b(?:terms?\s*(?:&|and)\s*conditions?\s*(?:apply|applied)?|t\s*&\s*c\s*(?:apply|applied)?|conditions?\s*apply)\b',
      r'\b(?:extra|additional|\+)?\s*\d{1,2}\s*%\s*(?:off|cashback|discount)?\s*(?:on|with|via)\s*[a-z0-9\s&]+(?:cards?|credit\s*cards?|debit\s*cards?|bank|upi|wallet|creadit\s*cards?)\b',
      r'\b(?:flat|up\s*to|upto|save|offer)?\s*\d{1,3}\s*%?\s*(?:to|-|–)\s*\d{1,3}\s*%(?:\s*(?:off|discount))?',
      r'\b(?:flat|up\s*to|upto|save|extra|additional|offer)?\s*\d{1,3}\s*%(?:\s*(?:off|discount|cashback))?',
      r'\b(?:flat|save)\s*(?:rs\.?|inr|₹|\$)?\s*\d+(?:\s*(?:off|discount))?',
      r'\b(?:special|festive|festival|anniversary|limited\s*(?:time|period))\s*(?:offers?|deals?)\b',
      r'\b(?:all\s*services|on\s*all\s*services|across\s*all\s*services|call\s*now|book\s*now|valid\s*till[^\n,;]*)\b',
    ];
    var result = text;
    for (final pattern in patterns) {
      result = result.replaceAll(RegExp(pattern, caseSensitive: false), '');
    }
    return result;
  }

  List<String> extractServicesFromBrief(String title, String description) {
    final cleaned = stripOfferBoilerplate(description);
    final result = <String>[];

    bool isValidService(String clean) {
      if (clean.length < 3 ||
          !RegExp(r'[a-z]', caseSensitive: false).hasMatch(clean)) {
        return false;
      }
      if (RegExp(
        r'^(and|or|for|with|call|book|http|www|flat|save|extra|limited|today|special|offer|offers|discount|terms|upto|up\s*to|only|just|\d+\s*%)',
        caseSensitive: false,
      ).hasMatch(clean)) {
        return false;
      }
      if (RegExp(r'^\d+(?:\s*-\s*\d+)?$').hasMatch(clean)) {
        return false;
      }
      return true;
    }

    final section = RegExp(
      r'(?:our\s*services?|services?|menu|treatments?|offerings?|packages?|highlights?):?\s*([\s\S]+)$',
      caseSensitive: false,
    ).firstMatch(cleaned);

    if (section != null) {
      for (final part in section.group(1)!.split(RegExp(r'[\r\n,•✓|\-]+'))) {
        var clean = part.replaceAll(RegExp(r'^[\s.]+|[\s.]+$'), '');
        clean = clean.replaceFirst(RegExp(r'^\d+[\.\)\-]\s*'), '');
        if (isValidService(clean)) result.add(_titleCase(clean));
      }
    }

    if (result.isEmpty) {
      for (final part in cleaned.split(RegExp(r'[\r\n,•✓|\-\.]+'))) {
        final clean = part.trim();
        if (clean.length <= 40 && isValidService(clean)) {
          result.add(_titleCase(clean));
        }
      }
    }

    return result.toSet().toList();
  }

  bool hasEnumeratedServicesInBrief(String title, String description) {
    final cleaned = stripOfferBoilerplate('$title $description'.toLowerCase());
    final parts = cleaned.split(RegExp(r'[,;\n\r•✓\-\/]+'));
    final meaningful = parts.where((part) {
      final p = part.trim();
      return p.length >= 3 &&
          RegExp(r'[a-z]', caseSensitive: false).hasMatch(p) &&
          !RegExp(
            r'^(and|or|with|for|the|all|services|offer|offers|off|any|our|service|upto|up\s*to)$',
            caseSensitive: false,
          ).hasMatch(p);
    }).length;
    return meaningful >= 2;
  }

  String? detectUrgencyBadgeText(String title, String description) {
    final match = RegExp(
      r'\b(limited\s*time(?:\s*offer)?|limited\s*period(?:\s*offer)?|today\s*only|weekend\s*only|festive\s*special|limited\s*seats|hurry\s*up|valid\s*till\s*[a-z0-9\s]+)\b',
      caseSensitive: false,
    ).firstMatch('$title $description');
    return match == null
        ? null
        : _titleCase(match.group(0)!.replaceAll(RegExp(r'\s+'), ' ').trim());
  }

  String? detectDisclaimerText(String title, String description) {
    final match = RegExp(
      r'\b(terms?\s*(?:&|and)\s*conditions?\s*(?:apply|applied)?|t\s*&\s*c\s*(?:apply|applied)?|conditions?\s*apply)\b',
      caseSensitive: false,
    ).firstMatch('$title $description');
    if (match == null) return null;
    final raw = match.group(0)!.replaceAll(RegExp(r'\s+'), ' ').trim();
    return RegExp(r't\s*&\s*c', caseSensitive: false).hasMatch(raw)
        ? '*T&C Apply'
        : '*Terms & Conditions Apply';
  }

  String? extractPriceAndHookFacts(String title, String description) {
    final brief = '$title $description';
    final first = RegExp(
      r'\b([a-z0-9\s&+\-]{0,30}?(?:at|@|starting\s*(?:at|from)?|under|just)\s*(?:rs\.?|inr|₹|\$)?\s*\d{2,6}(?:\s*/\-)?)(?!\s*%)\b',
      caseSensitive: false,
    ).firstMatch(brief);
    if (first != null) {
      final fact = first.group(1)!.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (fact.length >= 4 &&
          !RegExp(
            r'%|\b(off|discount|upto|up\s*to)\b',
            caseSensitive: false,
          ).hasMatch(fact)) {
        return fact;
      }
    }
    final second = RegExp(
      r'((?:₹|rs\.?|inr)\s*\d{2,6}(?:\s*/\-)?(?:\s*[a-z0-9\s]{0,20})?)(?!\s*%)',
      caseSensitive: false,
    ).firstMatch(brief);
    if (second != null) {
      final fact = second.group(1)!.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (!RegExp(
        r'%|\b(off|discount)\b',
        caseSensitive: false,
      ).hasMatch(fact)) {
        return fact;
      }
    }
    return null;
  }

  // -------------------------- CTA & Art Direction ---------------------------

  String? getContactActionLabel(
    String title,
    String description, {
    String categoryName = '',
    String businessAbout = '',
    bool hasOffer = false,
  }) {
    final brief = '$title $description'.toLowerCase();
    final fullContext = '$brief ${businessAbout.toLowerCase()}';
    final cat = categoryName.toLowerCase();

    final hasExplicitActionWord = RegExp(
      r'\b(book|reserve|appointment|slot|table|order|delivery|takeaway|parcel|dine|buffet|thali|feast|buy|shop|enroll|register|admission|join|trial|demo|visit|walk\s*in|drop\s*by|enquiry|enquire|call\s*now|contact\s*us|package|tour|combo|menu)\b',
    ).hasMatch(brief);

    final isPureGreetingOrTribute = RegExp(
      r'\b(happy\s+[a-z]{3,}|shubh\s+[a-z]{3,}|wishing\s+(?:you|all|everyone)|warm\s+wishes|heartfelt\s+wishes|greetings|jayanti|punyatithi|diwas|divas|purnima|utsav|death\s*anniversary|remembrance|memorial|tribute|condolence|closed\s+today|holiday\s+notice|thank\s+you\s+for\s+\d+|years\s+of\s+(?:trust|excellence|service))\b',
    ).hasMatch(brief);

    if (!hasExplicitActionWord &&
        (isPureGreetingOrTribute ||
            detectFestivalOrCelebrationContext(title, description) ||
            RegExp(r'\b(wish|blessing|prayer)\b').hasMatch(brief))) {
      return null;
    }

    if (!hasExplicitActionWord) {
      return null;
    }

    if (RegExp(r'\b(delivery|home\s*delivery|takeaway|order\s*online|parcel)\b')
        .hasMatch(brief)) {
      return _pick(['Order Now', 'Order Today', 'Order Online']);
    }

    if (RegExp(
      r'\b(dine\s*in|dining|buffet|thali|feast|family\s*(?:dinner|lunch|dining|restaurant)|banquet)\b',
    ).hasMatch(fullContext)) {
      if (RegExp(r'\b(table|reserve|reservation|book)\b').hasMatch(brief)) {
        return _pick(['Reserve Table', 'Book A Table', 'Dine In Today']);
      }
      return _pick([
        'Dine In Today',
        'Visit Now',
        'Reserve Table',
        'Visit Us',
        'Book A Table',
        'Order Now',
      ]);
    }

    if (RegExp(
      r'\b(appointment|book|booking|reserve|reservation|schedule|slot|table)\b',
    ).hasMatch(brief)) {
      if (RegExp(r'\b(restaurant|cafe|bar|pub|bistro|diner|lounge|hotel)\b')
          .hasMatch(cat)) {
        return _pick(['Reserve Table', 'Dine In Today', 'Book Now']);
      }
      if (RegExp(
        r'\b(salon|beauty|spa|hair|skin|clinic|doctor|dentist|consult|therapy|veterinary|vet|animal\s*care|pet\s*care|checkup)\b',
      ).hasMatch('$cat $fullContext')) {
        return _pick(['Book Appointment', 'Book Visit', 'Book Now']);
      }
      if (RegExp(
        r'\b(automobile|automotive|car|bike|motorcycle|mechanic|garage|service|cleaning|repair|ac\s*service)\b',
      ).hasMatch('$cat $fullContext')) {
        return _pick(['Book Service', 'Schedule Visit', 'Book Now']);
      }
      return _pick(['Book Now', 'Visit Now', 'Reserve Now']);
    }

    if (RegExp(
      r'\b(visit|walk\s*in|drop\s*by|showroom|outlet|store|new\s*branch)\b',
    ).hasMatch(brief)) {
      return _pick(['Visit Now', 'Visit Us Today', 'Drop By Today']);
    }

    if (RegExp(r'\b(free\s*trial|demo|consultation|test\s*drive|inspection)\b')
        .hasMatch(brief)) {
      if (RegExp(r'\b(car|bike|auto|vehicle|drive)\b')
          .hasMatch('$cat $fullContext')) {
        return _pick(['Book Test Drive', 'Visit Showroom', 'Book Now']);
      }
      if (RegExp(r'\b(gym|fitness|yoga|dance|music|class|academy)\b')
          .hasMatch('$cat $fullContext')) {
        return _pick(['Book Free Trial', 'Join Now', 'Visit Studio']);
      }
      return _pick(['Free Consultation', 'Book Consultation', 'Enquire Now']);
    }

    if (RegExp(r'\b(join|register|admission|enroll|enrol|membership|batch)\b')
        .hasMatch(brief)) {
      return _pick(['Enroll Now', 'Join Today', 'Register Now']);
    }

    if (RegExp(
      r'\b(package|tour|trip|holiday|getaway|resort|hotel|stay|trek|travel)\b',
    ).hasMatch(brief)) {
      return _pick(['Explore Packages', 'Book Your Stay', 'Enquire Now']);
    }

    if (RegExp(
      r'\b(restaurant|cafe|cater|food|kitchen|dining|bistro|pizzeria|hotel|dhaba)\b',
    ).hasMatch('$cat $fullContext')) {
      return _pick([
        'Dine In Today',
        'Visit Now',
        'Reserve Table',
        'Explore Menu',
        'Order Now',
      ]);
    }

    if (RegExp(r'\b(bakery|cake|pastry|sweet|mithai)\b')
        .hasMatch('$cat $fullContext')) {
      return _pick(['Order Now', 'Visit Store', 'Pre-Book Now', 'Visit Now']);
    }

    if (RegExp(
      r'\b(beauty|salon|parlour|spa|hair|makeup|nail|skincare|wellness|grooming|barber|tattoo)\b',
    ).hasMatch('$cat $fullContext')) {
      return _pick([
        'Book Appointment',
        'Book Now',
        'Visit Salon',
        'Reserve Slot',
      ]);
    }

    if (RegExp(
      r'\b(health|doctor|clinic|dental|dentist|hospital|therapy|physio|ayurved|homeopath|diagnostic|veterinary|vet|animal\s*care|pet\s*care)\b',
    ).hasMatch('$cat $fullContext')) {
      return _pick([
        'Book Consultation',
        'Book Visit',
        'Schedule Checkup',
        'Book Appointment',
      ]);
    }

    if (RegExp(
      r'\b(travel|tour|tourism|resort|vacation|trek|homestay|holiday|staycation)\b',
    ).hasMatch('$cat $fullContext')) {
      return _pick(['Book Now', 'Explore Packages', 'Plan Your Trip']);
    }

    if (RegExp(
      r'\b(automobile|automotive|car|bike|motorcycle|mechanic|garage|service\s*station|puncture|tyre|wash|detailing)\b',
    ).hasMatch('$cat $fullContext')) {
      return _pick(['Book Service', 'Visit Workshop', 'Schedule Service']);
    }

    if (RegExp(
      r'\b(fitness|gym|gyms|workout|yoga|crossfit|sports|martial|zumba)\b',
    ).hasMatch('$cat $fullContext')) {
      return _pick([
        'Join Now',
        'Book Free Trial',
        'Start Today',
        'Visit Studio',
      ]);
    }

    if (RegExp(
      r'\b(education|coaching|school|college|institute|academy|class|tuition|training|course)\b',
    ).hasMatch('$cat $fullContext')) {
      return _pick(['Enroll Now', 'Apply Today', 'Join Batch', 'Visit Campus']);
    }

    if (RegExp(
      r'\b(real\s*estate|property|builder|construction|interior|architect|decor|furniture)\b',
    ).hasMatch('$cat $fullContext')) {
      return _pick(['Enquire Now', 'Book Site Visit', 'Visit Showroom']);
    }

    if (RegExp(
      r'\b(retail|shopping|clothing|fashion|jewellery|jewelry|electronics|appliances|mobile|computer|store|boutique)\b',
    ).hasMatch('$cat $fullContext')) {
      return _pick([
        'Shop Now',
        'Visit Store',
        'Explore Collection',
        'Grab The Deal',
      ]);
    }

    if (RegExp(
      r'\b(cleaning|repair|electrician|plumber|carpenter|pest|painter|appliance|ac\s*service)\b',
    ).hasMatch('$cat $fullContext')) {
      return _pick(['Book Service', 'Schedule Today', 'Book Now']);
    }

    if (RegExp(
      r'\b(consult|legal|advocate|lawyer|accountant|ca|financial|tax|software|it\s*service|agency)\b',
    ).hasMatch('$cat $fullContext')) {
      return _pick(['Book Consultation', 'Enquire Now', 'Connect With Us']);
    }

    return null;
  }

  String getRandomCtaDirection(String? contactAction) {
    if (contactAction == null || contactAction.trim().isEmpty) {
      return "No call-to-action button is needed for this post. Keep the artwork natural and free of forced 'Order Now' or 'Book Now' buttons.";
    }

    final action = contactAction.trim();
    final selectedTreatment = _pick([
      'a sleek capsule button',
      "an understated editorial typographic lockup with a directional arrow (e.g. '$action →') and no bulky box",
      'a translucent frosted glass button with a hairline border',
      'a crisp minimalist rectangular tag',
      'a warm gradient or satin-finish accent chip',
      "a clean underlined action phrase with a subtle chevron (e.g. '$action ›')",
      'a compact rounded-corner badge',
    ]);

    return 'Include a tasteful action element reading "$action" (or refine the exact 2-3 word action phrase—like Dine In, Visit Now, Book Now, Reserve Table, or Order Now—if a variant fits the brief words more naturally), styled as $selectedTreatment. Position it organically inside the upper 76% of the canvas where it best balances the visual scene and reading flow (beside the headline, near the upper/middle hero edge, or in a clean pocket of negative space—never locked to a fixed spot, never overlapping faces/products or the top-left 180px logo area, and STRICTLY NEVER in the bottom 24% reserved for scene flow and the address footer).';
  }

  String getRandomCardOfferDirection(String? secondaryOffer) {
    if (secondaryOffer == null || secondaryOffer.trim().isEmpty) return '';
    final selectedTreatment = _pick([
      'a slender horizontal ribbon or subtle accent strip',
      'a frosted glass tag framing a tiny minimalist card icon and the savings text',
      'an angled geometric seal or crisp modern stamp lockup',
      'a high-contrast perk line integrated cleanly into the typography hierarchy',
      'a delicate hairline wireframe plaque',
      'an understated typographic callout accented with a small star or diamond mark',
    ]);

    return 'CRITICAL IMPORTANT OFFER — Feature "${secondaryOffer.trim()}" verbatim using $selectedTreatment, positioned strictly inside the upper 72% of the canvas (e.g., directly beneath the primary discount badge, beside the headline, or inside the upper copy stack). STRICTLY FORBIDDEN from placing this card offer in the bottom 25% or near the bottom corners so it NEVER collides with or gets hidden behind the address bar.';
  }

  String getRandomServicePresentationMode() => _pick([
    'weave the offerings smoothly into a short editorial package or experience line with zero bullet dots',
    'display each item as an individual light minimalist chip or floating tag arranged cleanly with subtle spacing',
    'distill the offerings into a crisp commercial benefit subheadline without brackets or bullet characters',
    'highlight the lead offering prominently while pairing the remaining items as clean inline perks',
    'present the items in a single flowing typographic row separated by fine dots (·) or subtle vertical hairline dividers',
  ]);

  String getRandomBrandHeaderDirection(
    String businessName,
    String? contactNumber,
  ) {
    final phone = _phone(contactNumber);
    final phoneText = phone.isNotEmpty ? ' and contact number "$phone"' : '';
    final chosen = _pick([
      'Render "$businessName" in refined, high-fashion editorial serif display lettering (medium-semibold luxury proportions with graceful spacing) paired with clean, well-spaced medium-weight tabular numerals$phoneText beside a delicate minimalist phone icon',
      'Anchor "$businessName"$phoneText inside a sleek frosted translucent glass header strip with a subtle 1px border, using crisp medium-weight modern geometric sans-serif typography and clean airy kerning',
      'Feature "$businessName" in elegant contemporary boutique lettering accented by fine golden/neutral hairline rules, paired with a slender, understated outlined pill displaying a small phone glyph$phoneText',
      'Style "$businessName" as a tasteful semi-bold modern editorial serif wordmark paired with crisp regular/medium numerals$phoneText inside a refined low-profile contrast tag',
      'Design a chic minimalist brand signature for "$businessName"$phoneText using sleek medium-weight contemporary typography with generous tracking and clean high-contrast legibility against the upper backdrop',
    ]);

    return '$chosen. TYPOGRAPHY & LEGIBILITY RULE: Keep the Business Name and Contact Number crisp, attractive, well-proportioned, and stylish—strictly avoid chunky ultra-heavy block fonts or raw Impact-style over-bolding, and keep phone digits cleanly spaced with zero overlapping characters.';
  }

  String getRandomCopyAngleDirection(
    String categoryName,
    String title,
    String description, {
    bool hasOffer = false,
  }) {
    final selectedAngle = _pick([
      "Craft a vivid, celebratory 3-5 word headline blending the exact occasion/mood in the brief with sensory richness tailored to $categoryName (completely reinventing phrasing every run rather than repeating 'Special Offer' or 'Honoring...').",
      'Open the 3-5 word headline with an engaging, joyful celebration or action phrase suited to $categoryName that brings the customer right into the occasion.',
      'Write a crisp editorial two-part headline (3-5 words total) uniting the exact festival/celebration name and the business experience, letting any offer badge highlight the deal.',
      "Center the 3-5 word headline on festive celebration, warmth, togetherness, or vibrant new beginnings explicitly tied to the brief's occasion (never drop the occasion name).",
      'Spotlight the signature attraction, festive feast, tour, or value hook alongside the celebration name in punchy, original advertising copy.',
      "Celebrate the occasion with confident, uplifting wording tailored specifically to $categoryName and the user's brief words—varying wording completely on every run.",
    ]);

    final selectedTypography = _pick([
      'Clean contemporary geometric sans-serif typography with crisp contrast ink matched to the background (avoid defaulting to gold serif).',
      'Modern high-contrast editorial serif paired with tracked minimalist sans-serif subcopy.',
      'One expressive calligraphic or brush accent word paired with clean bold sans-serif for the rest.',
      'Bold Swiss-style display lettering with tight tracking and a vibrant modern accent hue.',
      "Refined artisanal display lettering tuned harmoniously to the scene's light and mood.",
    ]);

    return "Copy approach: $selectedAngle MANDATORY OCCASION RULE: If a festival or celebration (e.g. Guru Nanak Jayanti, New Year, Diwali, etc.) is named in the brief, ALWAYS keep that occasion explicitly visible in the headline or prominent celebration line (never replace 'New Year' with 'New Horizons' or omit 'Guru Nanak Jayanti'), and NEVER repeat the word 'Honoring' on joyful festivals—use fresh celebratory wording every time. Typography style: $selectedTypography";
  }

  String getRandomAestheticDirection(String title, String description) {
    final isVibrantCelebration = detectFestivalOrCelebrationContext(
      title,
      description,
    );

    if (isVibrantCelebration) {
      final approach = _pick([
        'Stage a lively, celebratory real-world or destination backdrop filled with genuine festival energy (e.g., vibrant fireworks/confetti/sparkles for New Year, festive glow/florals for Indian festivals) seamlessly integrated with the business offering and clean typography space.',
        'Compose a vibrant, modern celebratory editorial poster pairing luminous festival atmosphere (sparkling lights, festive skyline, or cultural heritage landmarks) with high-impact photography of the business offering.',
        'Capture authentic joyful lifestyle celebration—happy patrons, families, or travelers celebrating together amidst clear festive energy (fireworks, warm lights, floral decor, or celebration sparks) with airy open space for typography.',
        'Frame an asymmetric editorial composition where vivid celebration vibes and the business hero scene command one side while bold celebratory typography aligns cleanly in the complementary open column.',
        'Stage a luminous architectural or scenic outdoor celebration glowing with festive lights, crisp celebratory depth, and vibrant color contrast (keeping upper sky/backdrop cleanly readable, never murky black).',
      ]);

      final light = _pick([
        'radiant golden celebration lighting with crisp luminous highlights and sparkling festive bokeh',
        'vibrant twilight celebratory glow illuminated by colorful fireworks/lanterns and warm flattering fill light on subjects',
        'bright sun-drenched festive daylight with crisp reflections and vivid true-to-life colors',
        'high-contrast editorial illumination with sparkling festive energy and crystal-clear detail',
      ]);

      final palette = _pick([
        'festive sapphire midnight blue, champagne gold, bright sparkle white, and vivid crimson accents',
        'sunlit ivory, warm terracotta, vibrant saffron marigold, and rich charcoal ink',
        'emerald green, warm cream, radiant gold, and crisp white typography',
        'lively contemporary festive jewel tones (royal ruby, bright marigold, teal, and crisp white)',
        'warm champagne gold, celebratory amber, and clean contrasting ivory/espresso accents',
      ]);

      return '$approach Lighting mood: $light. Color harmony: $palette.';
    }

    final approach = _pick([
      'Use an airy sunlit split composition: clean bright negative space on one side (left 45%) for crisp dark typography, balanced by vibrant hero photography spanning full height on the other side.',
      'Shoot from a clean 90-degree overhead flat-lay perspective over a tactile surface (stone, linen, wood, or terracotta), arranging key subjects around an open negative-space pocket for typography.',
      'Compose a modern editorial magazine poster pairing a smooth, luminous graphic color area seamlessly with vivid studio photography of the business subjects.',
      'Frame an asymmetric layout where the hero scene commands the left and lower space while typography aligns cleanly down the right column over calm background space.',
      'Design a vibrant, energetic contemporary poster with bold modern hues, crisp studio spotlighting on the core subjects, and clean contrast.',
      'Capture authentic candid lifestyle joy—happy patrons or staff interacting naturally with the offering in warm natural daylight, leaving clean airy space for text.',
    ]);

    final light = _pick([
      'high-key studio daylight with soft clean fill light and crisp reflections',
      'bright morning natural window light casting soft airy shadows and vivid true colors',
      'crisp contemporary editorial lighting with clean highlights and zero muddy dark corners',
      'warm golden-hour natural sunlight with radiant rim highlights',
      'soft diffused ambient lighting with rich detail and clear contrast',
    ]);

    final palette = _pick([
      'sunlit ivory, warm terracotta, saffron accents, and crisp charcoal ink',
      'emerald green, warm alabaster cream, brass accents, and crisp white text',
      'soft pastel minimalism (warm cream, blush rose, sage mint, and deep plum ink)',
      'warm champagne, limestone neutral, ruby accents, and deep espresso ink',
      'clean Nordic editorial tones (warm sand, crisp off-white, olive, and bold black ink)',
    ]);

    return '$approach Lighting mood: $light. Color harmony: $palette.';
  }

  bool detectFestivalOrCelebrationContext(String title, String description) {
    final brief = '$title $description'.toLowerCase();

    final suffixOrGeneralPattern = RegExp(
      r'\b[a-z]*(?:puja|pujan|utsav|utsavam|mahotsav|jayanti|punyatithi|punya\s*tithi|diwas|divas|parv|parva|purnima|poornima|ekadashi|ashtami|navami|dashami|chaturthi|chaturdashi|tritiya|dwitiya|dwadashi|saptami|shashthi|amavasya|sankranti|thiruvizha|panduga|habba|mela|jatra|yatra|wari|teej|padwa|dooj|duj|beej|phonta|tika|chauth|baras|teras|terash|vrat|tyohar|vivah|sohala)\b',
    );

    final standalonePattern = RegExp(
      r'\b(new\s*year|diwali|deepavali|dhanteras|dhantrayodashi|annakut|chopda|dev\s*diwali|holi|dhulivandan|rangpanchami|holika|dussehra|dasara|navratri|garba|dandiya|lohri|baisakhi|vaisakhi|pongal|bhogi|mattupongal|kaanum|onam|thiruvonam|vishu|ugadi|yugadi|puthandu|pohela\s*boishakh|noboborsho|bihu|nuakhai|bathukamma|makar|uttarayan|khichdi|pola|bail\s*pola|maha\s*shivratri|shivratri|gurpurab|bandi\s*chhor|prakash\s*purab|rakhi|raksha\s*bandhan|janmashtami|gokulashtami|dahi\s*handi|thaipusam|gangaur|basant|vasant|kumbh|palkhi|paryushan|cheti\s*chand|jhulelal|pateti|nowruz|jamshedi|losar|saga\s*dawa|hornbill|wangala|eid|ramzan|ramadan|bakrid|muharram|milad|christmas|xmas|easter|good\s*friday|thanksgiving|halloween|valentine|celebrat|festival|festive|grand\s*opening|birthday|anniversary|jubilee)\b',
    );

    return suffixOrGeneralPattern.hasMatch(brief) ||
        standalonePattern.hasMatch(brief);
  }

  String getCopyLanguageDirection(String title, String description) {
    final source = '$title $description'.trim();
    if (source.runes.any((r) => r >= 0x0900 && r <= 0x097F)) {
      return 'The user supplied Devanagari text. Keep all copy in the same source language and Devanagari script; distinguish Marathi from Hindi using the supplied wording and do not default to Hindi based on the festival. Do not transliterate or replace it with another language.';
    }
    if (RegExp(r'[A-Za-z]').hasMatch(source)) {
      return 'The supplied title and description use Latin script. Keep the campaign copy in the language actually used by those fields (English when they are English). A South Asian festival name is a proper name, not a request to switch to Hindi or another language. Do not translate or transliterate the copy.';
    }
    return 'Detect the language and script from the supplied title and description. Keep all copy in that same language and script. Do not infer a language from the festival name, region, or business category, and do not transliterate.';
  }

  String getFestivalArtDirection(String title, String description) {
    final chosenVisualApproach = _pick([
      'a seamless, magazine-grade artistic digital illustration or painterly editorial portrait blended softly into the background sky/atmosphere (NO wooden table frame, NO garland draped on a tabletop frame)',
      'an iconic sacred or historical architectural landmark masterpiece bathed in golden/festive radiance (for instance: Suvarna Mandir / Golden Temple illuminated over sacred water for Guru Nanak Jayanti, Parliament/Ashoka Stambha heritage for Dr. Babasaheb Ambedkar Jayanti, historic Sahyadri Raigad fort for Chhatrapati Shivaji Maharaj Jayanti)',
      'a striking contemporary graphic double-exposure or sculpted golden/bronze silhouette artwork integrated seamlessly into the poster design rather than a physical photo frame',
      'a dignified editorial poster vignette featuring authentic symbolic heritage and radiant festival spirit with clean modern composition (ZERO cheap wooden table picture frames)',
    ]);

    return '''Deeply analyze every word in Title ("$title") and Description ("$description") to recognize ANY festival, regional celebration, national observance, anniversary, Jayanti, Punyatithi, tribute, or cultural event:
  * STRICT BAN ON REPETITIVE TABLETOP WOODEN FRAMES: NEVER generate a literal wooden picture frame with marigold garlands resting on a table! That pattern looks repetitive and unnatural. Instead, if ANY historical leader, freedom fighter, saint, reformer, or revered figure is named or implied (for any Jayanti, Punyatithi, Birthday, or Tribute—e.g. Dr. Babasaheb Ambedkar, Guru Nanak Dev Ji, Chhatrapati Shivaji Maharaj, Mahatma Gandhi, Shaheed Bhagat Singh, Swami Vivekananda, Savitribai Phule, Netaji Subhas Chandra Bose, APJ Abdul Kalam, Gautama Buddha, Mahavira, or anyone else), express it uniquely via $chosenVisualApproach.
  * HONORIFIC FULL NAMES IN COPY & VISUALS (HIGHEST RESPECT): Always use full, respectful honorific names in generated text/headlines—never abbreviate (write "Dr. Babasaheb Ambedkar" not 'Dr. Ambedkar'; "Chhatrapati Shivaji Maharaj" not 'Shivaji'; "Guru Nanak Dev Ji"; "Mahatma Gandhi").
  * CULTURAL & DIETARY HARMONY: If a business is a restaurant/food venue celebrating a sacred or auspicious festival (such as Dhanteras, Diwali, Lakshmi Pujan, Guru Nanak Jayanti, Ganesh Chaturthi, Ram Navami, Mahavir Jayanti, Navratri, etc.), NEVER render meat, prawns, lobster, or non-veg dishes unless explicitly requested—show pure vegetarian celebratory feasts, traditional sweets, or clean heritage artistry.
  * MANDATORY PHYSICAL FESTIVAL TRANSFORMATION (NEVER JUST TEXT): Simply putting a festival name in the headline is NEVER enough! Even for non-decor businesses (such as a Travel Agency, Salon, Clinic, or Restaurant), you MUST visibly transform the physical environment itself—draping doors/railings/arches with marigold torans and warm fairy lights, placing prominent glowing lit clay diyas, gleaming brass kalash, rangoli, festive lanterns, or bursting fireworks directly inside the hero scene so anyone instantly feels the exact festival vibe at first glance.
  * UNMISTAKABLE CELEBRATION ENERGY & VIBE (INCLUDING ALL SMALL & REGIONAL INDIAN FESTIVALS): Match the scene's atmosphere deeply to the exact celebration named—even small, local, or regional Indian festivals (e.g., Gudi Padwa, Makar Sankranti, Kojagiri Purnima, Narali Purnima, Ashadhi Ekadashi, Bail Pola, Tulsi Vivah, Vat Purnima, Hartalika Teej, Karwa Chauth, Chhath Puja, Gangaur, Bhogi, Bihu, Nuakhai, Bathukamma, Ugadi, Vishu, Puthandu, Pohela Boishakh, Thaipusam, Cheti Chand, Losar, Rath Yatra, Vasubaras, Bhai Dooj, Govardhan Puja, or town melas/utsavs). Autonomously pull THAT specific celebration's authentic traditional symbols, rituals, attire, flowers, foods, and festive lighting prominently into the visual foreground—for Dhanteras/Diwali: glowing diyas, lush marigold garlands, brass kalash/lamps, warm golden festive radiance; for New Year: bursting fireworks, confetti & festive sparkle; for Guru Nanak Jayanti: Suvarna Mandir / Golden Temple glow, Nishan Sahib, serene Gurdwara arches, warm prasad/feast.
  * IF NO FESTIVAL OR TRIBUTE IS PRESENT: Keep the scene 100% focused on the real commercial business story, products, or celebration described in the user's words.''';
  }

  String getSeasonalAndThemeArtDirection(String title, String description) =>
      'Adopt the exact campaign context, milestone, seasonal weather, or event tone expressed in "$title" and "$description" directly into the scene\'s lighting, environment, wardrobe, props, and customer emotion—tailored uniquely to this business rather than falling back to fixed stock milestone seals, canned ribbons, or generic templates.';

  String extractBriefKeywordDirection(String title, String description) {
    final combined = '$title. $description'.trim();
    if (combined.isEmpty || combined == '.') {
      return 'Faithfully depict the core products or services typical for this business category.';
    }

    final priceHook = extractPriceAndHookFacts(title, description);
    final priceMandate = priceHook != null
        ? ' CRITICAL FACT TO PRESERVE: The brief explicitly specifies "$priceHook". You MUST preserve this exact price/value hook accurately inside the subheadline or highlight text without dropping the price number.'
        : '';

    return 'EXACT WORDS & SUBJECTS TO VISUALIZE: The user\'s brief specifically states: "$title" (details: "$description"). The generated artwork MUST explicitly depict the real physical objects, actions, tools, foods, treatments, or environments directly mentioned in those words (never substitute generic stock scenery).$priceMandate';
  }

  String getPromotionArtDirection(
    String title,
    String description, {
    bool? hasOffer,
    String? explicitOffer,
    String? secondaryOffer,
    String? urgencyBadge,
    bool? hasEnumeratedServices,
  }) {
    final detected = detectOfferInBrief(title, description);
    final resolvedHasOffer = hasOffer ?? detected.hasOffer;
    final resolvedPrimary = explicitOffer ?? detected.primary;
    final resolvedSecondary = secondaryOffer ?? detected.secondary;
    final resolvedUrgency =
        urgencyBadge ?? detectUrgencyBadgeText(title, description);
    final resolvedHasEnum =
        hasEnumeratedServices ??
        hasEnumeratedServicesInBrief(title, description);

    if (!resolvedHasOffer ||
        ((resolvedPrimary == null || resolvedPrimary.isEmpty) &&
            (resolvedSecondary == null || resolvedSecondary.isEmpty))) {
      return 'This brief contains NO discount or offer. Strictly omit any discount badges, percentage stickers, sale tags, price labels, or urgency seals.';
    }

    final badgeStyle = _pick([
      'a frosted translucent glass rounded badge with crisp editorial typography',
      'a vivid color-pop scalloped sticker harmonizing with the artwork palette',
      'a perforated ticket-stub or notched price tag with clean modern borders',
      'an angled corner ribbon or sleek sash with condensed display numerals',
      'a refined typographic stamp enclosed in a thin circular or oval wireframe outline',
      'an embossed metallic seal with confident numerals',
      'a geometric diamond or hexagon badge with crisp color contrast',
      'a layered origami paper tag tucked naturally near the main message',
    ]);

    final badgePlacement = _pick([
      'in the upper-right open area',
      'beside the main headline inside the copy zone',
      'balanced in clean negative space opposite the hero subject',
      'near the brand header while keeping the top-left 180px logo area completely empty',
      'floating near the top-right corner with soft depth',
    ]);

    final secondaryDirective =
        resolvedSecondary != null && resolvedSecondary.isNotEmpty
        ? ' Also display the partner offer "$resolvedSecondary" cleanly in negative space so bank/card savings stand out without repeating the primary badge shape.'
        : '';

    final urgencyDirective =
        resolvedUrgency != null && resolvedUrgency.isNotEmpty
        ? ' Include an understated accent tag reading "$resolvedUrgency" near the headline (never as a bullet item).'
        : '';

    final servicesGuidance = !resolvedHasEnum
        ? " Craft a fresh, concise subtitle adopting the brief's exact value hooks or prices rather than generic boilerplate, without repeating or truncating the primary badge's '% off' percentage."
        : " Present enumerated offerings cleanly without bullet lists or brackets, and without repeating or truncating the primary badge's '% off' percentage.";

    return 'Feature the primary offer "${resolvedPrimary ?? resolvedSecondary}" inside $badgeStyle, positioned $badgePlacement (never alter or truncate offer numbers like ranges).$secondaryDirective$urgencyDirective$servicesGuidance';
  }

  String getServiceArtDirection({
    required String categoryName,
    required String businessAbout,
    required String title,
    required String description,
  }) {
    final aboutInfo = businessAbout.trim().isNotEmpty
        ? ' (${businessAbout.trim()})'
        : '';
    final brief = '$categoryName $businessAbout $title $description'
        .toLowerCase();

    final perspective = _pick([
      'depict the authentic hero product, dish, craft, or treatment in crisp commercial close-up or editorial framing tailored directly to $categoryName',
      'capture real people—patrons, families, or skilled specialists—naturally immersed in the experience of $categoryName with warm, candid emotion',
      'stage the real physical environment, workspace, or dining/service atmosphere of $categoryName cleanly showcasing its core offerings',
    ]);

    var accuracyNote = '';
    if (RegExp(r'\b(bike\s*garage|two\s*wheeler|motorcycle|scooter|bullet)\b')
            .hasMatch(brief) &&
        !RegExp(r'\b(car|cars|four\s*wheeler)\b').hasMatch(brief)) {
      accuracyNote = ' Ensure two-wheelers/motorcycles are depicted accurately (not cars).';
    } else if (RegExp(
      r'\b(dental|dentist|clinic|doctor|hospital|medical|diagnostic)\b',
    ).hasMatch(brief)) {
      accuracyNote = ' Ensure spotless, reassuring modern clinical hygiene and genuine warmth.';
    }

    return 'Adopt the exact words and business identity of "$categoryName"$aboutInfo: $perspective. Visually bring to life any concrete dishes, items, treatments, or moments mentioned in the title/description rather than using generic stock filler.$accuracyNote';
  }

  // -------------------------- Creative variation ----------------------------

  String buildCreativeVariationDirection() {
    final layouts = [
      'Asymmetric editorial composition.',
      'Minimal luxury composition with negative space.',
      'Dynamic diagonal composition.',
      'Cinematic close-up perspective.',
      'Premium magazine-style composition.',
      'Immersive environmental composition.',
    ];
    final palettes = [
      'Warm ivory, terracotta and muted gold.',
      'Deep navy, champagne gold and cream.',
      'Emerald, beige and copper.',
      'Burgundy, blush and metallic gold.',
      'Charcoal, silver and electric blue.',
      'Coral, teal and soft neutrals.',
    ];
    final lights = [
      'Soft natural daylight.',
      'Dramatic cinematic side lighting.',
      'Golden-hour highlights.',
      'High-key studio lighting.',
      'Bright diffused commercial lighting.',
    ];
    final nonce = DateTime.now().microsecondsSinceEpoch;
    return '''FRESH CREATIVE DESIGN — GENERATION $nonce
LAYOUT: ${_pick(layouts)}
PALETTE: ${_pick(palettes)}
LIGHTING: ${_pick(lights)}
Do not reuse a previous composition, background, camera angle, lighting, or visual hierarchy.
Do not simply recolour the previous design. Keep all business and campaign facts unchanged.''';
  }

  String buildBrandingDirection({
    required String businessName,
    required String? contactNumber,
  }) {
    final phone = _phone(contactNumber);
    return '''BUSINESS BRANDING:
- Render the exact business name "$businessName".
- ${phone.isEmpty ? 'Do not include a phone number.' : 'Render the exact contact number "$phone" once only.'}
- Preserve every character and digit.
- Do not generate a logo; Flutter overlays the original logo separately.
- Keep the top-left 180x180 logo safe area clean.''';
  }

  // -------------------------- Sanitization helpers --------------------------

  String _sanitizeOfferLeaks(
    String input,
    String? primary,
    String? secondary,
    String sourceBrief,
  ) {
    final primaryOffer = (primary ?? '').trim();
    final secondaryOffer = (secondary ?? '').trim();

    final allowedBriefNumbers = <String>{};
    if (sourceBrief.isNotEmpty) {
      final briefNoPct = sourceBrief.replaceAll(
        RegExp(
          r'\b\d{1,3}\s*%?\s*(?:to|-|–)\s*\d{1,3}\s*%|\b\d{1,3}\s*%',
          caseSensitive: false,
        ),
        ' ',
      );
      for (final m in RegExp(r'\b(\d[\d,]*)\b').allMatches(briefNoPct)) {
        allowedBriefNumbers.add(m.group(1)!.replaceAll(',', ''));
      }
    }

    final offerNumbers = <String>{};
    if (primaryOffer.isNotEmpty) {
      for (final m in RegExp(r'\b(\d{1,3})\b').allMatches(primaryOffer)) {
        final n = m.group(1)!;
        if (!allowedBriefNumbers.contains(n)) {
          offerNumbers.add(n);
        }
      }
    }

    final preserved = <String, String>{};
    var tokenIndex = 0;
    String protect(RegExp regex, String text) =>
        text.replaceAllMapped(regex, (m) {
          final token = '__BIZ_PROTECTED_OFFER_${tokenIndex++}__';
          preserved[token] = m.group(0)!;
          return token;
        });

    var text = input;

    // 1. Protect explicit secondary / card offer & card-linked discount phrases
    if (secondaryOffer.isNotEmpty) {
      final secRegexStr = RegExp.escape(secondaryOffer)
          .replaceAll(RegExp(r'\s+'), r'\s+');
      text = protect(RegExp(secRegexStr, caseSensitive: false), text);
      text = protect(
        RegExp(
          r'\b(?:extra\s+)?\d{1,3}\s*%\s*(?:off|discount|cashback)\s+(?:on|with|via)\s+(?:card|credit\s+card|debit\s+card|bank|upi)\b',
          caseSensitive: false,
        ),
        text,
      );
    }

    // 2. Protect full percentage range expressions (e.g. "UPTO 20% - 35% OFF")
    text = protect(
      RegExp(
        r'\b(?:(?:up\s*to|upto|flat|save)\s+)?\d{1,3}\s*%?\s*(?:-|to|–|—)\s*\d{1,3}\s*%(?:\s*(?:off|discount))?',
        caseSensitive: false,
      ),
      text,
    );

    if (primaryOffer.isNotEmpty) {
      final isRangeOffer = RegExp(
        r'\b\d{1,3}\s*%?\s*(?:-|to|–|—)\s*\d{1,3}\s*%',
        caseSensitive: false,
      ).hasMatch(primaryOffer);

      if (isRangeOffer) {
        text = text.replaceAll(
          RegExp(
            r'[ \t]*\|[ \t]*(?:(?:with|enjoy|get|save|grab|avail|availing)\s+)?(?:(?:up\s*to|upto|flat)\s+)?\d{1,3}\s*%\s*(?:off|discount)\b[ \t]*',
            caseSensitive: false,
          ),
          ' | ',
        );
        text = text.replaceAll(
          RegExp(
            r'(?:[ \t]*\b(?:with|enjoy|get|save|grab|avail|availing)\b)?(?:[ \t]+\b(?:up\s*to|upto|flat)\b)?[ \t]+\d{1,3}\s*%\s*(?:off|discount)\b(?:\s+(?:plus|and)\b)?',
            caseSensitive: false,
          ),
          '',
        );
        text = text.replaceAll(
          RegExp(
            r'\b(?:(?:with|enjoy|get|save|grab|avail|availing)\s+)?(?:(?:up\s*to|upto|flat)\s+)?\d{1,3}\s*%\s*(?:off|discount)\b(?:[ \t]*\|[ \t]*|[ \t]+)?',
            caseSensitive: false,
          ),
          '',
        );
      } else {
        final priRegexStr = RegExp.escape(primaryOffer)
            .replaceAll(RegExp(r'\s+'), r'\s+');
        text = protect(RegExp(priRegexStr, caseSensitive: false), text);
        text = text.replaceAll(
          RegExp(
            r'[ \t]*\b(?:with|enjoy|get|save|grab|avail|availing)\b(?:[ \t]+\b(?:up\s*to|upto|flat)\b)?[ \t]+\d{1,3}\s*%\s*(?:off|discount)\b',
            caseSensitive: false,
          ),
          '',
        );
      }
    }

    // 3. Strip fabricated prices unless present in the brief
    text = text.replaceAllMapped(
      RegExp(
        r'(?:[ \t]+(?:at|with|for|only|just))?[ \t]*\b(?:price|mrp|cost|rate|worth|starting\s*(?:at|from)?|under)\s*(?::|-|is|of)?\s*(?:rs\.?|inr|₹|\$)?\s*(\d[\d,]*)(?:\s*/\s*-)?\b',
        caseSensitive: false,
      ),
      (m) => allowedBriefNumbers.contains(m.group(1)!.replaceAll(',', ''))
          ? m.group(0)!
          : '',
    );
    text = text.replaceAllMapped(
      RegExp(
        r'(?:[ \t]+(?:at|only|just|from|for))?[ \t]*(?:₹|rs\.?|inr|\$)[ \t]*(\d[\d,]*)(?:\s*/\s*-)?\b',
        caseSensitive: false,
      ),
      (m) => allowedBriefNumbers.contains(m.group(1)!.replaceAll(',', ''))
          ? m.group(0)!
          : '',
    );

    // 4. Strip orphan offer numbers (e.g. "Offer 30", "Save 30", or bare "30" in quotes)
    if (offerNumbers.isNotEmpty) {
      final numGroup = offerNumbers.map(RegExp.escape).join('|');
      text = text.replaceAll(
        RegExp(
          '(?:[ \\t]*\\b(?:offer|offers|with|enjoy|get|save|grab|avail|availing|flat|upto|up\\s*to|at|only|just)\\b)[ \\t]+(?:$numGroup)\\b(?!\\s*(?:%|px|mm|deg|degree|degrees|th|st|nd|rd|\\d))',
          caseSensitive: false,
        ),
        '',
      );

      text = text.replaceAllMapped(RegExp(r'"([^"\n]+)"'), (qm) {
        var inner = qm.group(1)!;
        inner = inner.replaceAll(
          RegExp(
            '(?:[ \\t]+\\b|\\b)(?:$numGroup)\\b(?!\\s*(?:%|px|mm|deg|th|st|nd|rd|\\d))[ \\t]*',
            caseSensitive: false,
          ),
          ' ',
        );
        inner = inner.trim().replaceAll(RegExp(r'[ \t]{2,}'), ' ');
        return '"$inner"';
      });
    }

    // Clean leftover separators/connectors/spacing after removals (replaceAllMapped preserves captures)
    text = text.replaceAll(
      RegExp(
        r'[ \t]+\b(?:and|with|plus|for)\b(?=[ \t]*[.,;!?|])',
        caseSensitive: false,
      ),
      '',
    );
    text = text.replaceAllMapped(
      RegExp(r'''(["'])[ \t]*\|[ \t]*'''),
      (m) => m.group(1)!,
    );
    text = text.replaceAllMapped(
      RegExp(r'''(?<=^|[\s:(])(["'])[ \t]+'''),
      (m) => m.group(1)!,
    );
    text = text.replaceAllMapped(
      RegExp(r'''[ \t]*\|[ \t]*(["'])'''),
      (m) => m.group(1)!,
    );
    text = text.replaceAllMapped(
      RegExp(r'[ \t]+([.,;!?])'),
      (m) => m.group(1)!,
    );
    text = text.replaceAll(RegExp(r'[ \t]{2,}'), ' ');

    for (final entry in preserved.entries) {
      text = text.replaceAll(entry.key, entry.value);
    }
    return text.trim();
  }

  String _phone(String? value) {
    if (value == null || value.trim().isEmpty) return '';
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 10 &&
        (digits.startsWith('91') || digits.startsWith('0'))) {
      return digits.substring(digits.length - 10);
     }
    return  digits.length == 10 ? digits : value.trim();
  }

  String _titleCase(String value) => value
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
      .join(' ');

  String _pick(List<String> values) => values[_random.nextInt(values.length)];
}

// import 'dart:math' as math;
//
// class AiImagePromptBuilder {
//   final math.Random _random;
//   AiImagePromptBuilder({math.Random? random})
//     : _random = random ?? math.Random.secure();
//
//   // Existing public method names are retained. The additional arguments are
//   // optional, so existing call sites can continue to compile.
//   String buildSystemPrompt({
//     required String businessName,
//     required String categoryName,
//     required String title,
//     required String description,
//     required String? contactNumber,
//     required String contactAction,
//     required String festivalDirection,
//     required String seasonalDirection,
//     required String keywordDirection,
//     required String promotionDirection,
//     required String serviceDirection,
//     required String languageDirection,
//     String businessAbout = '',
//     String? primaryOffer,
//     String? secondaryOffer,
//     String? urgencyBadge,
//     String? disclaimerText,
//     List<String>? extractedServices,
//     bool? hasEnumeratedServices,
//     String? ctaDirection,
//     String? cardOfferDirection,
//     String? servicePresentationMode,
//     String? brandHeaderDirection,
//     String? copyAngleDirection,
//     String? aestheticDirection,
//   }) {
//     final detected = detectOfferInBrief(title, description);
//     final mainOffer = primaryOffer ?? detected.primary;
//     final bankOffer = secondaryOffer ?? detected.secondary;
//     final hasOffer = mainOffer != null || bankOffer != null;
//     final services =
//         extractedServices ?? extractServicesFromBrief(title, description);
//     final hasServices =
//         hasEnumeratedServices ??
//         (services.length >= 2 ||
//             hasEnumeratedServicesInBrief(title, description));
//     final urgency = urgencyBadge ?? detectUrgencyBadgeText(title, description);
//     final disclaimer =
//         disclaimerText ?? detectDisclaimerText(title, description);
//     final action = contactAction.trim().isNotEmpty
//         ? contactAction
//         : (getContactActionLabel(
//                 title,
//                 description,
//                 categoryName: categoryName,
//                 businessAbout: businessAbout,
//               ) ??
//               '');
//
//     final phone = _phone(contactNumber);
//     final phoneRule = phone.isEmpty
//         ? 'Do not include a phone number.'
//         : 'Exact contact number: "$phone". Render it once only, without changing, adding, removing, swapping, or repeating any digit. Digit check: ${phone.split('').join(' ')}.';
//
//     final offerRule = hasOffer && mainOffer != null
//         ? '''
// - PRIMARY OFFER BADGE: Render "$mainOffer" exactly once in a bespoke compact badge.
// - Preserve every number, range, word, and offer condition exactly.
// - Never repeat, paraphrase, shorten, or truncate its percentage in the headline or subtitle.
// ${bankOffer != null ? '- SECONDARY BANK/CARD OFFER: "$bankOffer". ${cardOfferDirection ?? getRandomCardOfferDirection(bankOffer)}' : '- Do not invent any bank, card, UPI, wallet, or payment benefit.'}
// ${urgency != null ? '- URGENCY ACCENT: Render "$urgency" as a subtle clean tag.' : ''}
// ${disclaimer != null ? '- REQUIRED DISCLAIMER: Render "$disclaimer" in readable micro-text near the offer, above the footer safe area.' : ''}
// '''
//         : '''
// - ZERO-OFFER POLICY: The brief has no confirmed discount or sale.
// - Do not render any discount badge, percentage sticker, sale tag, price label, or urgency seal.
// ${disclaimer != null ? '- REQUIRED DISCLAIMER: "$disclaimer".' : ''}
// ''';
//
//     final priceFact = extractPriceAndHookFacts(title, description);
//     final priceRule = priceFact == null
//         ? 'Never invent prices, rates, currency amounts, or bare standalone numbers.'
//         : 'Preserve only the exact supplied price/value fact "$priceFact". Never invent another price.';
//     final serviceRule = hasServices && services.isNotEmpty
//         ? 'Actual offerings: ${services.join(', ')}. Present them using ${servicePresentationMode ?? getRandomServicePresentationMode()}. Never use a vertical bullet list.'
//         : 'Write one fresh concise subtitle based on the brief. Do not invent services or use bullet points.';
//
//     return '''
// You are an elite commercial art director and image-prompt architect creating publication-grade Canva-Pro / Behance-quality social media advertisements.
//
// BUSINESS:
// - Name: "$businessName"
// - Category: "$categoryName"
// - About: ${businessAbout.trim().isEmpty ? 'Not provided' : businessAbout}
// - $phoneRule
//
// CAMPAIGN:
// - Title: "$title"
// - Description: "$description"
//
// PRIORITY BRAND HEADER:
// - Render the exact business name "$businessName".
// - ${phone.isEmpty ? 'Do not generate any phone number.' : 'Render "$phone" once only.'}
// - ${brandHeaderDirection ?? getRandomBrandHeaderDirection(businessName, phone)}
// - Use crisp, moderate, refined typography. Avoid clunky ultra-heavy block fonts and overlapping digits.
//
// EXACT COPY STRUCTURE:
// 1. Business name and exact phone number, if provided.
// 2. Original 3–5 word headline tailored to $categoryName. Retain any named festival or occasion.
// 3. ${hasOffer && mainOffer != null ? 'One compact badge showing "$mainOffer" exactly.' : 'No offer badge. No discount or sale text.'}
// 4. $serviceRule
// 5. ${action.isEmpty ? 'No CTA. Do not force a button.' : 'Content-matched CTA "$action", ${ctaDirection ?? 'styled organically inside the upper 76%.'}'}
// 6. ${disclaimer ?? 'No disclaimer unless explicitly present in the brief.'}
//
// OFFER RULES:
// $offerRule
//
// CONTENT ACCURACY:
// - $priceRule
// - Never invent a price, service, deadline, product, claim, contact detail, or payment benefit.
// - Never repeat a primary offer percentage in subcopy.
// - Never use vertical bullet lists, checkmarks, or PowerPoint-style service lists.
// - Never write "Our Services" above bullet points.
// - Avoid repetitive "[Festival] Special Offer" and "Honoring..." headlines.
// - Use the complete respectful name of the historical or religious
//   figure explicitly mentioned in the CURRENT campaign title.
// - Never introduce a different historical or religious figure.
// - Never reuse a person from a previous campaign.
// - Do not insert example festival names or religious figures
//   into an unrelated campaign.
//
// ==================================================
// CURRENT FESTIVAL ISOLATION — HIGHEST PRIORITY
// ==================================================
//
// CURRENT TITLE:
// "$title"
//
// CURRENT DESCRIPTION:
// "$description"
//
// CURRENT FESTIVAL DIRECTION:
// $festivalDirection
//
// DESIGN UNIQUENESS — REQUIRED FOR THIS GENERATION:
// - Treat every request as a brand-new campaign and create a visibly different design from previous generated images.
// - Follow this run's selected visual approach, camera perspective, palette, lighting, typography, and composition as one coherent art direction. Do not fall back to the same template, layout, palette, focal placement, or headline treatment.
// - Do not default to dark brown and gold, beige flat-lays, a centered headline with a badge below it, or a repeated header/footer template. Use those only when the selected direction specifically calls for them.
// - Make the real campaign subject the visual focal point. Keep the scene and composition specific to the supplied title, description, business, and category.
// - Do not reuse people, poses, props, backgrounds, architecture, or visual motifs from any earlier generation. Do not mix unrelated festival traditions.
// - Use vivid, clear commercial lighting and a distinct palette. Avoid muddy, underexposed backgrounds and generic stock imagery.
// - Render only the exact supplied business name, phone, campaign copy, offer, and required disclaimer. Do not add decorative words, pseudo-text, fake signs, or filler lettering.
//
// STRICT RULES:
//
// 1. Every image generation is a completely NEW campaign.
// 2. Read the current title and description from scratch.
// 3. Never reuse the festival, people, religious figures,
//    clothing, architecture, props, background or rituals
//    from a previous image.
// 4. The current festival direction is the ONLY source
//    for festival-specific visual elements.
// 5. Do not automatically show Guru Nanak, Golden Temple,
//    Sikh devotees, Nishan Sahib or langar.
// 6. Show Sikh elements ONLY when the current campaign
//    explicitly refers to Guru Nanak Jayanti or Gurpurab.
// 7. Show Maharashtrian Gudi ONLY for Gudi Padwa.
// 8. Show Holi colours ONLY for Holi.
// 9. Show kites ONLY for Sankranti when relevant.
// 10. Never mix two different festival traditions.
// 11. If no festival is mentioned, do not create festival imagery.
// 12. Generate a fresh scene, fresh people, fresh camera angle
//     and fresh composition for the current campaign.
//
// ABSOLUTE RULE:
// The current title and description override all previous
// campaigns and all unrelated visual examples.
//
// CREATIVE DIRECTION:
// - Copy and typography: ${copyAngleDirection ?? getRandomCopyAngleDirection(categoryName, title, description)}
// - Visual composition: ${aestheticDirection ?? getRandomAestheticDirection(title, description)}
// - Festival / occasion: $festivalDirection
// - Seasonal / campaign context: $seasonalDirection
// - Exact brief subjects: $keywordDirection
// - Offer styling: $promotionDirection
// - Business craft / scene: $serviceDirection
//
// LAYOUT AND SAFE AREAS:
// - Full-bleed natural scene from top to bottom. No horizontal cutoff, blank slab, artificial floor barrier, or bottom colour patch.
// - Keep ALL generated text, CTA, offer badges, card offers, and disclaimers inside the upper 76% of the canvas.
// - Bottom 24% must remain free of generated text and badges for Flutter's address footer and watermark.
// - Keep top-left 180x180px completely clear for the original business logo overlay.
// - Do not generate an address, street name, location, road name, pincode, logo, or watermark.
// - Never place an offer behind or over the address footer.
//
// LANGUAGE:
// $languageDirection
//
// Output only the complete detailed master image prompt. No preamble or explanation.
// ''';
//   }
//
//   String buildUserPrompt({
//     required String businessName,
//     required String categoryName,
//     required String businessAbout,
//     required String title,
//     required String description,
//     required String? contactNumber,
//     required String contactAction,
//     required String festivalDirection,
//     required String seasonalDirection,
//     required String keywordDirection,
//     required String promotionDirection,
//     required String serviceDirection,
//     required String languageDirection,
//     String? primaryOffer,
//     String? secondaryOffer,
//     String? urgencyBadge,
//     String? disclaimerText,
//     List<String>? extractedServices,
//     bool? hasEnumeratedServices,
//     String? ctaDirection,
//     String? cardOfferDirection,
//     String? servicePresentationMode,
//     String? brandHeaderDirection,
//     String? copyAngleDirection,
//     String? aestheticDirection,
//   }) {
//     final detected = detectOfferInBrief(title, description);
//     final offer = primaryOffer ?? detected.primary;
//     final bank = secondaryOffer ?? detected.secondary;
//     final services =
//         extractedServices ?? extractServicesFromBrief(title, description);
//     final hasServices =
//         hasEnumeratedServices ??
//         (services.length >= 2 ||
//             hasEnumeratedServicesInBrief(title, description));
//     final urgency = urgencyBadge ?? detectUrgencyBadgeText(title, description);
//     final disclaimer =
//         disclaimerText ?? detectDisclaimerText(title, description);
//     final phone = _phone(contactNumber);
//     final action = contactAction.trim().isEmpty ? null : contactAction.trim();
//
//     final noFakePrice = extractPriceAndHookFacts(title, description) == null
//         ? 'Do not fabricate prices such as ₹499, Rs 999, or orphan numbers.'
//         : 'Preserve only the exact price/value fact "${extractPriceAndHookFacts(title, description)}".';
//     final servicesText = hasServices && services.isNotEmpty
//         ? 'Services from brief: ${services.join(', ')}. Presentation: ${servicePresentationMode ?? getRandomServicePresentationMode()}. No vertical bullets.'
//         : 'Write one original subtitle. No bullets and no invented services.';
//
//     return '''
// BUSINESS PROFILE:
// - Business: "$businessName"
// - Category: "$categoryName"
// - About: ${businessAbout.trim().isEmpty ? 'Not provided' : businessAbout}
// - Phone: ${phone.isEmpty ? 'None provided' : phone}
// ${phone.isEmpty ? 'Do not invent a phone number.' : 'Exact phone digits: ${phone.split('').join(' ')}. Render as "$phone" with zero changes.'}
//
// POST / OFFER BRIEF:
// - Title: "$title"
// - Description: "$description"
//
// COPY AND DESIGN:
// - Create a high-end Canva-Pro / sponsored Instagram advertisement, not a PowerPoint slide.
// - Use moderate, elegant typography and a balanced 20–35 word copy structure.
// - Headline: original 3–5 words, tailored to $categoryName, retaining any named occasion.
// - ${offer == null ? 'NO OFFER BADGE: Do not add a percentage, discount, sale seal, or price badge.' : 'PRIMARY OFFER: Render "$offer" exactly once in a compact badge. Never repeat or truncate the percentage in subcopy.'}
// ${bank != null ? 'SECONDARY OFFER: Render "$bank" verbatim, separate from the primary badge. ${cardOfferDirection ?? ''}' : 'Do not invent bank/card/UPI offers.'}
// ${urgency != null ? 'Urgency tag: "$urgency".' : ''}
// ${disclaimer != null ? 'Required disclaimer: "$disclaimer".' : ''}
// - $servicesText
// - ${action == null ? 'No CTA is appropriate. Do not force a button.' : 'Only use this content-matched CTA if appropriate: "$action". ${ctaDirection ?? ''}'}
// - $noFakePrice
// - No vertical bullet lists, checkmarks, fake claims, fake prices, or repeated cliché taglines.
//
// MANDATORY LAYOUT:
// - Full-bleed seamless scene. No bottom slab, cutoff, or blank patch.
// - All text, CTA, offer badges, and disclaimer must stay above Y=770 (upper 76%).
// - Bottom 24% is reserved for Flutter address and watermark overlays; generate no text or badges there.
// - Top-left 180x180px is reserved for the original business logo; keep it empty.
// - Do not generate an address, location, pincode, logo, or watermark.
//
// CREATIVE DIRECTION:
// - Festival: $festivalDirection
// - Season / theme: $seasonalDirection
// - Brief keywords: $keywordDirection
// - Promotion: $promotionDirection
// - Business service: $serviceDirection
// - Brand header: ${brandHeaderDirection ?? getRandomBrandHeaderDirection(businessName, phone)}
// - Copy and typography: ${copyAngleDirection ?? getRandomCopyAngleDirection(categoryName, title, description)}
// - Visual composition: ${aestheticDirection ?? getRandomAestheticDirection(title, description)}
// - Language: $languageDirection
//
// Return only the detailed master image prompt.
// ''';
//   }
//
//   String buildFinalPrompt({
//     required String generatedPrompt,
//     required String businessName,
//     required String? contactNumber,
//     required String categoryName,
//     required String title,
//     required String description,
//     required String festivalDirection,
//     required String seasonalDirection,
//     required String keywordDirection,
//     required String promotionDirection,
//     required String serviceDirection,
//     required String languageDirection,
//     String? primaryOffer,
//     String? secondaryOffer,
//     String? urgencyBadge,
//     String? disclaimerText,
//   }) {
//     var prompt = generatedPrompt.trim();
//
//     // ---------------------------------------------------------
//     // 1. CLEAN GENERATED PROMPT
//     // ---------------------------------------------------------
//
//     prompt = prompt
//         .replaceFirst(
//           RegExp(r'^(Here is|Below is|Prompt:)[^\n]*\n+', caseSensitive: false),
//           '',
//         )
//         .trim();
//
//     prompt = prompt.replaceAll(
//       RegExp(
//         r'clean outer margin border|outer margin border|white border|decorative border|framed inside a card|card layout with border',
//         caseSensitive: false,
//       ),
//       'borderless full-bleed composition',
//     );
//
//     prompt = prompt.replaceAll(
//       RegExp(
//         r'at the (very )?bottom( edge| corner| bar)?|along the (very )?bottom( edge)?|in the footer bar|touching the bottom edge|bottom-most edge|bottom[- ](right|left|center)|lower[- ](right|left) corner',
//         caseSensitive: false,
//       ),
//       'inside the upper 72% safe zone, well above the address footer',
//     );
//
//     prompt = prompt.replaceAll(
//       RegExp(
//         r'with bullet points|as a bulleted list|bullet points?|bullet list|list with dots|with checkmarks?',
//         caseSensitive: false,
//       ),
//       'as elegant modern subheadlines or horizontal tag chips',
//     );
//
//     prompt = prompt.replaceAll(
//       RegExp(r'\bour services:?', caseSensitive: false),
//       '',
//     );
//
//     prompt = prompt.replaceAll(RegExp(r'[•✓✔▪▫]'), '');
//
//     // ---------------------------------------------------------
//     // 2. PHONE NUMBER
//     // ---------------------------------------------------------
//
//     final phone = _phone(contactNumber);
//
//     if (phone.isNotEmpty) {
//       prompt = prompt.replaceAllMapped(RegExp(r'\b\d{10}\b'), (_) => phone);
//     }
//
//     // ---------------------------------------------------------
//     // 3. DETECT EXACT OFFERS FROM USER INPUT
//     // ---------------------------------------------------------
//
//     final detected = detectOfferInBrief(title, description);
//
//     final offer = primaryOffer ?? detected.primary;
//     final bank = secondaryOffer ?? detected.secondary;
//
//     final sourceBrief = '$title\n$description';
//
//     final hasOffer = offer != null || bank != null;
//
//     // ---------------------------------------------------------
//     // 4. DETECT REAL RUPEE AMOUNT
//     // ---------------------------------------------------------
//
//     // A number alone is NOT a price.
//     // ₹500 / Rs. 500 / INR 500 are explicit monetary amounts.
//     //
//     // 20% / 40% / 23% are percentages, NOT prices.
//
//     final hasExplicitRupeeAmount = RegExp(
//       r'(?:₹|rs\.?\s*|inr\s*)\s*\d[\d,]*(?:\.\d{1,2})?',
//       caseSensitive: false,
//     ).hasMatch(sourceBrief);
//
//     final currencyInstruction = hasExplicitRupeeAmount
//         ? '''
// INDIAN CURRENCY RULE:
//
// - The user explicitly supplied an Indian Rupee amount.
// - Use ₹ only for actual monetary amounts.
// - Preserve the exact numerical amount.
// - Never convert the amount into another currency.
// - Never add ₹ before or after a percentage.
// - Never invent any additional price.
// '''
//         : '''
// NO MONETARY AMOUNT PROVIDED:
//
// - The user has NOT supplied any actual monetary price.
// - Do NOT display ₹ anywhere in this advertisement.
// - Do NOT display any foreign currency symbol.
// - Do NOT display USD, INR, or Rs as a price.
// - Do NOT invent any monetary amount.
// - Percentage discounts are NOT currency amounts.
// - Display percentage discounts using the % symbol only.
// - NEVER put ₹ before a percentage.
// - NEVER convert a percentage into a currency amount.
// ''';
//
//     // ---------------------------------------------------------
//     // 5. SANITIZE GENERATED OFFER CLAIMS
//     // ---------------------------------------------------------
//
//     prompt = _sanitizeOfferLeaks(prompt, offer, bank, sourceBrief);
//
//     // Remove a currency symbol accidentally attached to a percentage.
//     prompt = prompt.replaceAll(
//       RegExp(r'₹\s*(?=\d{1,3}\s*%)', caseSensitive: false),
//       '',
//     );
//
//     // Remove invented monetary amounts when the user supplied
//     // no actual monetary amount.
//     if (!hasExplicitRupeeAmount) {
//       prompt = prompt.replaceAll(
//         RegExp(
//           r'(?:₹|rs\.?\s*|inr\s*)\s*\d[\d,]*(?:\.\d{1,2})?',
//           caseSensitive: false,
//         ),
//         '',
//       );
//     }
//
//     // ---------------------------------------------------------
//     // 6. NO OFFER = NO GENERATED DISCOUNT
//     // ---------------------------------------------------------
//
//     if (!hasOffer) {
//       prompt = prompt.replaceAll(
//         RegExp(
//           r'[^.\n]*(?:\b\d{1,3}\s*%\s*(?:off|discount)?|discount\s*badge|offer\s*badge|sale\s*badge|percentage\s*(?:off\s*)?badge|percent\s*off|special\s*offer\s*badge|sale\s*sticker)[^.\n]*[.\n]?',
//           caseSensitive: false,
//         ),
//         '',
//       );
//
//       prompt = prompt.replaceAll(
//         RegExp(
//           r'\b(?:\d{1,3}\s*%\s*off|discount\s*badge|offer\s*badge|sale\s*badge)\b',
//           caseSensitive: false,
//         ),
//         '',
//       );
//     }
//
//     // ---------------------------------------------------------
//     // 7. URGENCY AND DISCLAIMER
//     // ---------------------------------------------------------
//
//     final urgency = urgencyBadge ?? detectUrgencyBadgeText(title, description);
//
//     final disclaimer =
//         disclaimerText ?? detectDisclaimerText(title, description);
//
//     // ---------------------------------------------------------
//     // 8. FINAL IMAGE PROMPT
//     // ---------------------------------------------------------
//
//     return '''
// $prompt
//
// ==================================================
// FINAL IMAGE GENERATION RULES
// ==================================================
//
// PRIORITY:
// The exact business information and campaign information supplied
// by the user always have higher priority than creative suggestions
// inside the generated prompt.
//
// Do not change, reinterpret, or invent any campaign facts.
//
// CANVAS:
//
// - 1024x1024 square 1:1 social media advertisement.
// - Premium commercial design.
// - Realistic lighting.
// - Full-bleed composition.
// - No outer border.
// - Professional advertisement layout.
//
// ==================================================
// EXACT BRANDING
// ==================================================
//
// Business name: "$businessName"
//
// - Render the exact business name.
// - Do not abbreviate or change spelling.
// - Render it clearly and visibly.
//
// ${phone.isEmpty ? '''
// - Do not render any phone number.
// ''' : '''
// Contact number: "$phone"
//
// - Render this exact number once only.
// - Preserve every digit.
// - Never generate a different phone number.
// '''}
//
// - Keep the top-left 180x180 area clear for the original Flutter logo.
// - Do not generate a replacement logo.
//
// ==================================================
// CAMPAIGN INFORMATION
// ==================================================
//
// TITLE:
// "$title"
//
// DESCRIPTION:
// "$description"
//
// STRICT RULES:
//
// - Preserve the exact campaign meaning.
// - Preserve all percentage values.
// - Preserve all dates and quantities.
// - Preserve the exact business and bank names.
// - Do not invent any claims.
// - Do not modify numerical values.
// - Do not invent a CTA.
// - Language and script: $languageDirection
//
// ==================================================
// EXACT OFFER PRESERVATION
// ==================================================
//
// ${offer != null ? '''
// PRIMARY OFFER:
//
// "$offer"
//
// IMPORTANT:
//
// - Render the exact primary offer.
// - Preserve all digits and percentage values.
// - Do not change the percentage range.
// - Do not shorten the offer.
// - Do not add a currency symbol.
// - Do not add another discount.
// - Render this offer only once.
// ''' : '''
// PRIMARY OFFER:
//
// No primary offer was supplied.
//
// - Do not generate any discount.
// - Do not generate a percentage badge.
// - Do not generate a sale badge.
// - Do not invent a promotional offer.
// '''}
//
// ${bank != null ? '''
// SECONDARY OFFER:
//
// "$bank"
//
// IMPORTANT:
//
// - Render the exact secondary offer separately.
// - Preserve the exact percentage.
// - Preserve the bank and card name.
// - Do not modify any digits.
// - Do not add a currency symbol.
// - Do not merge it with the primary offer.
// ''' : '''
// SECONDARY OFFER:
//
// No secondary offer was supplied.
//
// - Do not invent a bank offer.
// - Do not invent a credit card discount.
// - Do not generate additional cashback claims.
// '''}
//
// ${urgency != null ? '''
// URGENCY TEXT:
//
// "$urgency"
//
// Use this text only if it fits naturally.
// ''' : '''
// Do not invent urgency text or fake deadlines.
// '''}
//
// ${disclaimer != null ? '''
// REQUIRED DISCLAIMER:
//
// "$disclaimer"
//
// Preserve the exact meaning.
// ''' : '''
// Do not invent legal disclaimers.
// '''}
//
// ==================================================
// PERCENTAGE VALIDATION — VERY IMPORTANT
// ==================================================
//
// Percentage discounts and monetary prices are completely different.
//
// A percentage is NOT a currency amount.
//
// Examples:
//
// - 20% OFF means twenty percent discount.
// - 40% OFF means forty percent discount.
// - 23% OFF means twenty-three percent discount.
//
// NEVER convert percentage values into monetary amounts.
//
// NEVER add ₹ before percentage values.
//
// NEVER modify percentage digits.
//
// NEVER create a new percentage range.
//
// For this campaign, the exact offers are:
//
// ${offer != null ? 'PRIMARY: $offer' : 'No primary offer.'}
//
// ${bank != null ? 'SECONDARY: $bank' : 'No secondary offer.'}
//
// The above values are the ONLY permitted promotional percentages.
//
// ==================================================
// INDIAN CURRENCY VALIDATION
// ==================================================
//
// $currencyInstruction
//
// Additional rules:
//
// - Do not create imaginary prices.
// - Do not add currency symbols to percentage discounts.
// - Do not display a monetary price unless supplied by the user.
// - Do not change a percentage into a rupee amount.
// - Do not create additional discount ranges.
//
// ==================================================
// CTA RULES
// ==================================================
//
// Only include a CTA explicitly supported by the title or description.
//
// Do not add generic:
//
// - Book Now
// - Call Now
// - Contact Us
// - Order Now
// - Shop Now
// - Learn More
//
// unless the source information supports it.
//
// ==================================================
// SAFE AREAS
// ==================================================
//
// BRANDING:
// X 30–990
// Y 30–155
//
// LOGO RESERVATION:
// X 0–180
// Y 0–180
//
// MAIN CAMPAIGN:
// X 30–990
// Y 160–760
//
// ALL GENERATED TEXT:
// Must end above Y=770.
//
// BOTTOM FOOTER:
// Y 770–1024
//
// - Keep footer free of generated text and badges.
// - Flutter will overlay the original address and watermark.
// - Do not generate address.
// - Do not generate location.
// - Do not generate road name.
// - Do not generate pincode.
// - Do not generate logo.
// - Do not generate watermark.
// - Nothing may overlap the address footer.
// - Background must continue naturally to the bottom.
// - No horizontal slab or blank patch.
//
// ==================================================
// BUSINESS CONTEXT
// ==================================================
//
// Category:
// "$categoryName"
//
// Festival:
// $festivalDirection
//
// Season:
// $seasonalDirection
//
// Keywords:
// $keywordDirection
//
// Promotion:
// $promotionDirection
//
// Business service:
// $serviceDirection
//
// ==================================================
// FINAL VALIDATION
// ==================================================
//
// Before generating the advertisement, verify:
//
// 1. Exact business name.
// 2. Exact phone number once, if provided.
// 3. Exact campaign title.
// 4. Exact campaign meaning.
// 5. Exact primary offer.
// 6. Exact secondary offer, if provided.
// 7. No invented percentage.
// 8. No invented price.
// 9. No currency symbol before any percentage.
// 10. No foreign currency.
// 11. No invented CTA.
// 12. No generated address or location.
// 13. No generated text below Y=770.
// 14. Top-left logo area remains clear.
// 15. All text is legible.
// 16. No text overlaps the hero subject.
//
// Generate the complete advertisement image, not background-only artwork.
// ''';
//   }
//
//   //   String buildFinalPrompt({
//   //     required String generatedPrompt,
//   //     required String businessName,
//   //     required String? contactNumber,
//   //     required String categoryName,
//   //     required String title,
//   //     required String description,
//   //     required String festivalDirection,
//   //     required String seasonalDirection,
//   //     required String keywordDirection,
//   //     required String promotionDirection,
//   //     required String serviceDirection,
//   //     required String languageDirection,
//   //     String? primaryOffer,
//   //     String? secondaryOffer,
//   //     String? urgencyBadge,
//   //     String? disclaimerText,
//   //   }) {
//   //     var prompt = generatedPrompt.trim();
//   //     prompt = prompt
//   //         .replaceFirst(
//   //           RegExp(r'^(Here is|Below is|Prompt:)[^\n]*\n+', caseSensitive: false),
//   //           '',
//   //         )
//   //         .trim();
//   //
//   //     prompt = prompt.replaceAll(
//   //       RegExp(
//   //         r'clean outer margin border|outer margin border|white border|decorative border|framed inside a card|card layout with border',
//   //         caseSensitive: false,
//   //       ),
//   //       'borderless full-bleed composition',
//   //     );
//   //     prompt = prompt.replaceAll(
//   //       RegExp(
//   //         r'at the (very )?bottom( edge| corner| bar)?|along the (very )?bottom( edge)?|in the footer bar|touching the bottom edge|bottom-most edge|bottom[- ](right|left|center)|lower[- ](right|left) corner',
//   //         caseSensitive: false,
//   //       ),
//   //       'inside the upper 72% safe zone, well above the address footer',
//   //     );
//   //     prompt = prompt.replaceAll(
//   //       RegExp(
//   //         r'with bullet points|as a bulleted list|bullet points?|bullet list|list with dots|with checkmarks?',
//   //         caseSensitive: false,
//   //       ),
//   //       'as an elegant modern subheadline or horizontal tag chips',
//   //     );
//   //     prompt = prompt.replaceAll(
//   //       RegExp(r'\bour services:?', caseSensitive: false),
//   //       '',
//   //     );
//   //     prompt = prompt.replaceAll(RegExp(r'[•✓✔▪▫]'), '');
//   //
//   //     final phone = _phone(contactNumber);
//   //     if (phone.isNotEmpty) {
//   //       prompt = prompt.replaceAllMapped(RegExp(r'\b\d{10}\b'), (_) => phone);
//   //     }
//   //
//   //     final detected = detectOfferInBrief(title, description);
//   //     final offer = primaryOffer ?? detected.primary;
//   //     final bank = secondaryOffer ?? detected.secondary;
//   //     prompt = _sanitizeOfferLeaks(prompt, offer, bank, '$title\n$description');
//   //
//   //     final hasOffer = offer != null || bank != null;
//   //     if (!hasOffer) {
//   //       // Remove generated promotional claims when the source brief has no offer.
//   //       prompt = prompt.replaceAll(
//   //         RegExp(
//   //           r'[^.\n]*(?:\b\d{1,3}\s*%\s*(?:off|discount)?|discount\s*badge|offer\s*badge|sale\s*badge|percentage\s*(?:off\s*)?badge|percent\s*off|special\s*offer\s*badge|sale\s*sticker)[^.\n]*[.\n]?',
//   //           caseSensitive: false,
//   //         ),
//   //         '',
//   //       );
//   //       prompt = prompt.replaceAll(
//   //         RegExp(
//   //           r'\b(?:\d{1,3}\s*%\s*off|discount\s*badge|offer\s*badge|sale\s*badge)\b',
//   //           caseSensitive: false,
//   //         ),
//   //         '',
//   //       );
//   //     }
//   //     final urgency = urgencyBadge ?? detectUrgencyBadgeText(title, description);
//   //     final disclaimer =
//   //         disclaimerText ?? detectDisclaimerText(title, description);
//   //
//   //     final sourceBrief = '$title\n$description';
//   //
//   // // ₹ is allowed ONLY when the user explicitly provides a rupee amount.
//   //     final hasExplicitRupeeAmount = RegExp(
//   //       r'(?:₹|rs\.?|inr)\s*\d[\d,]*',
//   //       caseSensitive: false,
//   //     ).hasMatch(sourceBrief);
//   //
//   //     final currencyInstruction = hasExplicitRupeeAmount
//   //         ? '''
//   // INDIAN CURRENCY RULE:
//   // - Use ₹ only for actual monetary amounts explicitly supplied by the user.
//   // - Preserve the exact numerical amount.
//   // - Never invent or convert prices.
//   // '''
//   //         : '''
//   // NO RUPEE AMOUNT PROVIDED — STRICT RULE:
//   // - The user has NOT provided any monetary amount.
//   // - Do NOT display ₹ anywhere in the image.
//   // - Do NOT display (\$) USD, Rs, INR, or any currency symbol.
//   // - Percentage discounts are NOT currency amounts.
//   // - Display percentage offers using percentage format only.
//   // - Never put ₹ before or after a percentage.
//   // ''';
//   //
//   //
//   //     return '''
//   // $prompt
//   //
//   // ==================================================
//   // FINAL IMAGE GENERATION RULES
//   // ==================================================
//   // CANVAS:
//   // - 1024x1024, square 1:1 social media advertisement.
//   // - Premium commercial design, realistic lighting, full-bleed scene, no outer border.
//   //
//   // EXACT BRANDING:
//   // - Business name: "$businessName" — render exactly, visibly, and without abbreviation.
//   // - ${phone.isEmpty ? 'Do not render a phone number.' : 'Contact number: "$phone" — render exactly once, digit-for-digit.'}
//   // - Place business name and phone in the upper branding area.
//   // - Keep top-left 180x180px clear for the Flutter logo overlay.
//   //
//   // CAMPAIGN:
//   // - Title: "$title"
//   // - Description: "$description"
//   // - Preserve the exact campaign meaning, offer conditions, dates, quantities, and price facts.
//   // - Do not invent claims, prices, deadlines, or a CTA.
//   // - Language/script: $languageDirection
//   //
//   // OFFER:
//   // ${hasOffer ? 'Render the exact primary offer "$offer" once only in the main promotional area.' : 'No offer was supplied. Absolutely no discount, sale, percentage, or offer badge.'}
//   // ${bank != null ? 'Render the exact secondary offer "$bank" separately.' : 'Do not invent any bank or card benefit.'}
//   // ${urgency != null ? 'Urgency text, if included: "$urgency".' : ''}
//   // ${disclaimer != null ? 'Required disclaimer: "$disclaimer".' : ''}
//   // Never repeat or truncate the offer percentage in the headline or subtitle.
//   //
//   // CTA:
//   // Only include a CTA explicitly supported by the title or description. Do not add generic Book Now, Call Now, Contact Us, Order Now, Shop Now, or Learn More without source support.
//   //
//   // SAFE AREAS:
//   // - Branding: X 30–990, Y 30–155, except logo reservation X 0–180, Y 0–180.
//   // - Main campaign: X 30–990, Y 160–760.
//   // - All generated text, offer badges, CTA, and disclaimers must end above Y=770.
//   // - Bottom footer: Y=770–1024. Keep it free of generated text and badges; Flutter overlays address and watermark.
//   // - Do not generate address, location, road name, pincode, logo, or watermark.
//   // - Nothing may overlap or appear below the address footer.
//   // - Full-bleed background must continue naturally to the bottom without a horizontal slab or blank patch.
//   //
//   // BUSINESS CONTEXT:
//   // - Category: "$categoryName"
//   // - Festival: $festivalDirection
//   // - Season: $seasonalDirection
//   // - Keywords: $keywordDirection
//   // - Promotion: $promotionDirection
//   // - Business service: $serviceDirection
//   //
//   // CURRENCY AND PERCENTAGE VALIDATION — HIGHEST PRIORITY:
//   //
//   // $currencyInstruction
//   //
//   // PERCENTAGE OFFER RULES:
//   //
//   // - A percentage is a discount rate, NOT a currency amount.
//   // - Never add ₹ before a percentage.
//   // - Never convert percentage values into currency.
//   // - Never modify percentage digits.
//   // - Never shorten, round, or truncate a percentage range.
//   //
//   // EXACT PRIMARY OFFER:
//   // "$offer"
//   //
//   // EXACT SECONDARY OFFER:
//   // "${bank ?? 'No secondary offer provided'}"
//   //
//   // For this campaign, the correct percentage formatting is:
//   //
//   // - Primary: UPTO 20% - 40% OFF
//   // - Secondary: Additional 23% OFF on ICICI Credit Card
//   //
//   // These are percentage discounts, not rupee amounts.
//   //
//   // NEVER generate:
//   // - ₹20% OFF
//   // - ₹40% OFF
//   // - ₹1% - ₹2% OFF
//   // - ₹23 OFF
//   // - Any invented currency amount.
//   //
//   // Preserve every percentage exactly as supplied.
//   //
//   // FINAL VALIDATION:
//   // 1. Exact business name.
//   // 2. Exact phone number once, if provided.
//   // 3. Supplied campaign title and description represented accurately.
//   // 4. No invented offer, price, CTA, address, or contact detail.
//   // 5. No generated text or badges in the bottom 24%.
//   // 6. Top-left logo area remains clear.
//   // 7. All text is legible and does not overlap the hero subject.
//   //
//   // Generate the complete advertisement image, not background-only artwork.
//   // ''';
//   //   }
//
//   // --------------------------- Offer extraction -----------------------------
//
//   ({bool hasOffer, String? primary, String? secondary}) detectOfferInBrief(
//     String title,
//     String description,
//   ) {
//     final brief = '$title\n$description';
//     String? primary;
//     String? secondary;
//
//     final range = RegExp(
//       r'\b((?:flat|up\s*to|upto|save)?\s*\d{1,3}\s*%?\s*(?:to|-|–)\s*\d{1,3}\s*%(?:\s*(?:off|discount))?)\b',
//       caseSensitive: false,
//     ).firstMatch(brief);
//
//     if (range != null) {
//       var text = range
//           .group(1)!
//           .trim()
//           .replaceAll(RegExp(r'\bup\s*to\b', caseSensitive: false), 'UPTO');
//       if (!RegExp(r'off|discount', caseSensitive: false).hasMatch(text)) {
//         text = '$text OFF';
//       }
//       text = text.replaceAllMapped(
//         RegExp(r'(\d+)\s*%?\s*(?:to|-|–)\s*(\d+)\s*%'),
//         (match) => '${match.group(1)}% - ${match.group(2)}%',
//       );
//       primary = text.replaceAll(RegExp(r'\s+'), ' ').toUpperCase();
//     } else {
//       final pct = RegExp(
//         r'\b((?:flat|up\s*to|upto|save)?\s*\d{1,3}\s*%(?:\s*(?:off|discount))?)\b',
//         caseSensitive: false,
//       ).firstMatch(brief);
//       final buyGet = RegExp(
//         r'\b(buy\s*\d+\s*(?:get|&|and)\s*\d+(?:\s*free)?)\b',
//         caseSensitive: false,
//       ).firstMatch(brief);
//       final flat = RegExp(
//         r'\b((?:flat|save)\s*(?:rs\.?|inr|₹|\$)?\s*\d+(?:\s*(?:off|discount))?)\b',
//         caseSensitive: false,
//       ).firstMatch(brief);
//       final named = RegExp(
//         r'\b(special\s*offers?|festive\s*offers?|festival\s*offers?|anniversary\s*offers?|limited\s*time\s*offers?|special\s*deals?|festive\s*deals?|mega\s*sale|flash\s*sale|clearance\s*sale|grand\s*sale)\b',
//         caseSensitive: false,
//       ).firstMatch(brief);
//
//       if (pct != null) {
//         var text = pct
//             .group(1)!
//             .trim()
//             .replaceAll(RegExp(r'\bup\s*to\b', caseSensitive: false), 'UPTO');
//         if (!RegExp(r'off|discount', caseSensitive: false).hasMatch(text)) {
//           text = '$text OFF';
//         }
//         primary = text.replaceAll(RegExp(r'\s+'), ' ').toUpperCase();
//       } else if (buyGet != null) {
//         primary = buyGet
//             .group(1)!
//             .replaceAll(RegExp(r'\s+'), ' ')
//             .toUpperCase();
//       } else if (flat != null) {
//         primary = flat.group(1)!.replaceAll(RegExp(r'\s+'), ' ').toUpperCase();
//       } else if (named != null) {
//         primary = named.group(1)!.replaceAll(RegExp(r'\s+'), ' ').toUpperCase();
//       }
//     }
//
//     final card = RegExp(
//       r'\b((?:extra|additional|\+)?\s*\d{1,2}\s*%\s*(?:off|cashback|discount)?\s*(?:on|with|via)\s*[a-z0-9\s&]*(?:cards?|credit\s*cards?|debit\s*cards?|bank|upi|wallet))\b',
//       caseSensitive: false,
//     ).firstMatch(brief);
//     if (card != null) {
//       var text = card.group(1)!.replaceAll(RegExp(r'\s+'), ' ').trim();
//       if (!RegExp(
//         r'off|cashback|discount',
//         caseSensitive: false,
//       ).hasMatch(text)) {
//         text = text.replaceFirstMapped(
//           RegExp(r'(\d+\s*%)'),
//           (m) => '${m.group(1)} OFF',
//         );
//       }
//       secondary = _titleCase(text).replaceAll(RegExp(r'\bOff\b'), 'OFF');
//     }
//
//     return (
//       hasOffer: primary != null || secondary != null,
//       primary: primary,
//       secondary: secondary,
//     );
//   }
//
//   String stripOfferBoilerplate(String text) {
//     final patterns = [
//       r'\b(?:terms?\s*(?:&|and)\s*conditions?\s*(?:apply|applied)?|t\s*&\s*c\s*(?:apply|applied)?|conditions?\s*apply)\b',
//       r'\b(?:extra|additional|\+)?\s*\d{1,2}\s*%\s*(?:off|cashback|discount)?\s*(?:on|with|via)\s*[a-z0-9\s&]+(?:cards?|credit\s*cards?|debit\s*cards?|bank|upi|wallet)\b',
//       r'\b(?:flat|up\s*to|upto|save|offer)?\s*\d{1,3}\s*%?\s*(?:to|-|–)\s*\d{1,3}\s*%(?:\s*(?:off|discount))?',
//       r'\b(?:flat|up\s*to|upto|save|extra|additional|offer)?\s*\d{1,3}\s*%(?:\s*(?:off|discount|cashback))?',
//       r'\b(?:flat|save)\s*(?:rs\.?|inr|₹|\$)?\s*\d+(?:\s*(?:off|discount))?',
//       r'\b(?:special|festive|festival|anniversary|limited\s*(?:time|period))\s*(?:offers?|deals?)\b',
//       r'\b(?:all\s*services|on\s*all\s*services|across\s*all\s*services|call\s*now|book\s*now|valid\s*till[^\n,;]*)\b',
//     ];
//     var result = text;
//     for (final pattern in patterns) {
//       result = result.replaceAll(RegExp(pattern, caseSensitive: false), '');
//     }
//     return result;
//   }
//
//   List<String> extractServicesFromBrief(String title, String description) {
//     final cleaned = stripOfferBoilerplate(description);
//     final result = <String>[];
//
//     bool valid(String value) {
//       final v = value.trim();
//       if (v.length < 3 || !RegExp(r'[a-z]', caseSensitive: false).hasMatch(v)) {
//         return false;
//       }
//       if (RegExp(
//         r'^(and|or|for|with|call|book|http|www|flat|save|extra|limited|today|special|offer|offers|discount|terms|upto|up\s*to|only|just|\d+\s*%)',
//         caseSensitive: false,
//       ).hasMatch(v)) {
//         return false;
//       }
//       return !RegExp(r'^\d+(?:\s*-\s*\d+)?$').hasMatch(v);
//     }
//
//     final section = RegExp(
//       r'(?:our\s*services?|services?|menu|treatments?|offerings?|packages?|highlights?):?\s*([\s\S]+)$',
//       caseSensitive: false,
//     ).firstMatch(cleaned);
//     final source = section?.group(1) ?? cleaned;
//     for (final part in source.split(RegExp(r'[\r\n,•✓|\-\.]+'))) {
//       var value = part.trim().replaceFirst(RegExp(r'^\d+[\.\)\-]\s*'), '');
//       if (value.length <= 40 && valid(value)) result.add(_titleCase(value));
//     }
//     return result.toSet().toList();
//   }
//
//   bool hasEnumeratedServicesInBrief(String title, String description) {
//     final cleaned = stripOfferBoilerplate('$title $description').toLowerCase();
//     final parts = cleaned.split(RegExp(r'[,;\n\r•✓\-\/]+'));
//     final meaningful = parts.where((part) {
//       final value = part.trim();
//       return value.length >= 3 &&
//           RegExp(r'[a-z]', caseSensitive: false).hasMatch(value) &&
//           !RegExp(
//             r'^(and|or|with|for|the|all|services|offer|offers|off|any|our|service|upto|up to)$',
//           ).hasMatch(value);
//     }).length;
//     return meaningful >= 2;
//   }
//
//   String? detectUrgencyBadgeText(String title, String description) {
//     final match = RegExp(
//       r'\b(limited\s*time(?:\s*offer)?|limited\s*period(?:\s*offer)?|today\s*only|weekend\s*only|festive\s*special|limited\s*seats|hurry\s*up|valid\s*till\s*[a-z0-9\s]+)\b',
//       caseSensitive: false,
//     ).firstMatch('$title $description');
//     return match == null ? null : _titleCase(match.group(0)!.trim());
//   }
//
//   String? detectDisclaimerText(String title, String description) {
//     final match = RegExp(
//       r'\b(terms?\s*(?:&|and)\s*conditions?\s*(?:apply|applied)?|t\s*&\s*c\s*(?:apply|applied)?|conditions?\s*apply)\b',
//       caseSensitive: false,
//     ).firstMatch('$title $description');
//     if (match == null) return null;
//     return RegExp(r't\s*&\s*c', caseSensitive: false).hasMatch(match.group(0)!)
//         ? '*T&C Apply'
//         : '*Terms & Conditions Apply';
//   }
//
//   String? extractPriceAndHookFacts(String title, String description) {
//     final brief = '$title $description';
//     final first = RegExp(
//       r'\b([a-z0-9\s&+\-]{0,30}?(?:at|@|starting\s*(?:at|from)?|under|just)\s*(?:rs\.?|inr|₹|\$)?\s*\d{2,6}(?:\s*/\-)?)(?!\s*%)\b',
//       caseSensitive: false,
//     ).firstMatch(brief);
//     if (first != null) {
//       final fact = first.group(1)!.replaceAll(RegExp(r'\s+'), ' ').trim();
//       if (fact.length >= 4 &&
//           !RegExp(
//             r'%|\b(off|discount|upto|up\s*to)\b',
//             caseSensitive: false,
//           ).hasMatch(fact)) {
//         return fact;
//       }
//     }
//     final second = RegExp(
//       r'((?:₹|rs\.?|inr)\s*\d{2,6}(?:\s*/\-)?(?:\s*[a-z0-9\s]{0,20})?)(?!\s*%)',
//       caseSensitive: false,
//     ).firstMatch(brief);
//     if (second != null) {
//       final fact = second.group(1)!.replaceAll(RegExp(r'\s+'), ' ').trim();
//       if (!RegExp(
//         r'%|\b(off|discount)\b',
//         caseSensitive: false,
//       ).hasMatch(fact)) {
//         return fact;
//       }
//     }
//     return null;
//   }
//
//   // -------------------------- PHP CTA and direction logic --------------------
//
//   String? getContactActionLabel(
//     String title,
//     String description, {
//     String categoryName = '',
//     String businessAbout = '',
//     bool hasOffer = false,
//   }) {
//     final brief = '$title $description'.toLowerCase();
//     final full = '$brief $businessAbout'.toLowerCase();
//     final cat = categoryName.toLowerCase();
//     final explicit = RegExp(
//       r'\b(book|reserve|appointment|slot|table|order|delivery|takeaway|parcel|dine|buffet|thali|feast|buy|shop|enroll|register|admission|join|trial|demo|visit|walk\s*in|drop\s*by|enquiry|enquire|call\s*now|contact\s*us|package|tour|combo|menu)\b',
//     ).hasMatch(brief);
//     final greeting = RegExp(
//       r'\b(happy\s+[a-z]{3,}|shubh\s+[a-z]{3,}|wishing\s+(you|all|everyone)|warm\s+wishes|greetings|jayanti|punyatithi|diwas|divas|purnima|utsav|tribute|condolence|memorial)\b',
//     ).hasMatch(brief);
//     if (!explicit &&
//         (greeting || detectFestivalOrCelebrationContext(title, description))) {
//       return null;
//     }
//     if (!explicit) return null;
//
//     List<String> choose(List<String> list) => list;
//     if (RegExp(r'\b(delivery|home\s*delivery|takeaway|order\s*online|parcel)\b')
//         .hasMatch(brief)) {
//       return _pick(choose(['Order Now', 'Order Today', 'Order Online']));
//     }
//     if (RegExp(
//       r'\b(appointment|book|booking|reserve|reservation|schedule|slot|table)\b',
//     ).hasMatch(brief)) {
//       if (RegExp(r'\b(restaurant|cafe|bar|pub|bistro|diner|lounge|hotel)\b')
//           .hasMatch(cat)) {
//         return _pick(choose(['Reserve Table', 'Dine In Today', 'Book Now']));
//       }
//       if (RegExp(
//         r'\b(salon|beauty|spa|hair|skin|clinic|doctor|dentist|consult|therapy)\b',
//       ).hasMatch('$cat $full')) {
//         return _pick(choose(['Book Appointment', 'Book Visit', 'Book Now']));
//       }
//       if (RegExp(
//         r'\b(automobile|automotive|car|bike|motorcycle|mechanic|garage|repair)\b',
//       ).hasMatch('$cat $full')) {
//         return _pick(choose(['Book Service', 'Schedule Visit', 'Book Now']));
//       }
//       return _pick(choose(['Book Now', 'Visit Now', 'Reserve Now']));
//     }
//     if (RegExp(r'\b(visit|walk\s*in|drop\s*by|showroom|outlet|store)\b')
//         .hasMatch(brief)) {
//       return _pick(choose(['Visit Now', 'Visit Us Today', 'Drop By Today']));
//     }
//     if (RegExp(r'\b(join|register|admission|enroll|enrol|membership|batch)\b')
//         .hasMatch(brief)) {
//       return _pick(choose(['Enroll Now', 'Join Today', 'Register Now']));
//     }
//     if (RegExp(
//       r'\b(package|tour|trip|holiday|getaway|resort|hotel|stay|trek|travel)\b',
//     ).hasMatch(brief)) {
//       return _pick(
//         choose(['Explore Packages', 'Book Your Stay', 'Enquire Now']),
//       );
//     }
//     if (RegExp(
//       r'\b(restaurant|cafe|food|kitchen|dining|bakery|cake|sweet|mithai)\b',
//     ).hasMatch('$cat $full')) {
//       return _pick(choose(['Visit Now', 'Explore Menu', 'Order Now']));
//     }
//     if (RegExp(
//       r'\b(beauty|salon|parlour|spa|hair|makeup|nail|wellness|grooming)\b',
//     ).hasMatch('$cat $full')) {
//       return _pick(choose(['Book Appointment', 'Book Now', 'Visit Salon']));
//     }
//     if (RegExp(
//       r'\b(health|doctor|clinic|dental|dentist|hospital|physio|diagnostic)\b',
//     ).hasMatch('$cat $full')) {
//       return _pick(
//         choose(['Book Consultation', 'Book Visit', 'Book Appointment']),
//       );
//     }
//     if (RegExp(r'\b(car|bike|motorcycle|garage|tyre|wash|detailing|repair)\b')
//         .hasMatch('$cat $full')) {
//       return _pick(
//         choose(['Book Service', 'Visit Workshop', 'Schedule Service']),
//       );
//     }
//     if (RegExp(
//       r'\b(education|coaching|school|college|academy|tuition|training|course)\b',
//     ).hasMatch('$cat $full')) {
//       return _pick(choose(['Enroll Now', 'Apply Today', 'Join Batch']));
//     }
//     if (RegExp(
//       r'\b(retail|shopping|clothing|fashion|jewellery|electronics|mobile|computer|boutique)\b',
//     ).hasMatch('$cat $full')) {
//       return _pick(choose(['Shop Now', 'Visit Store', 'Explore Collection']));
//     }
//     return null;
//   }
//
//   String getRandomCtaDirection(String? action) {
//     if (action == null || action.isEmpty) {
//       return 'No CTA button is needed. Do not force Order Now or Book Now.';
//     }
//     final styles = [
//       'a sleek capsule button',
//       'an understated editorial typographic lockup with a directional arrow and no bulky box',
//       'a translucent frosted-glass button with a hairline border',
//       'a crisp minimalist rectangular tag',
//       'a warm gradient or satin-finish accent chip',
//       'a clean underlined action phrase with a subtle chevron',
//       'a compact rounded-corner badge',
//     ];
//     return 'Include a tasteful action element reading "$action", styled as ${_pick(styles)}. Position it organically inside the upper 76% where it balances the visual scene; never fix it to the same position, overlap people or products, enter the top-left 180px logo area, or place it in the bottom 24% footer.';
//   }
//
//   String getRandomCardOfferDirection(String? offer) {
//     if (offer == null || offer.isEmpty) return '';
//     final styles = [
//       'a slender horizontal ribbon or subtle accent strip',
//       'a frosted-glass tag framing a tiny minimalist card icon and savings text',
//       'an angled geometric seal or crisp modern stamp lockup',
//       'a high-contrast perk line integrated into the typography hierarchy',
//       'a delicate hairline wireframe plaque',
//       'an understated typographic callout with a small star or diamond mark',
//     ];
//     return 'CRITICAL: Feature "$offer" verbatim using ${_pick(styles)} strictly inside the upper 72%, beneath the primary offer or beside the headline, never in the bottom 25% or near the footer corners.';
//   }
//
//   String getRandomServicePresentationMode() => _pick([
//     'weave offerings into a short editorial package or experience line with zero bullet dots',
//     'display each item as an individual light minimalist chip or floating tag with subtle spacing',
//     'distil offerings into a crisp commercial benefit subheadline without brackets or bullet characters',
//     'highlight the lead offering and pair the remaining items as clean inline perks',
//     'present the items in one flowing typographic row separated by fine dots or subtle vertical hairlines',
//   ]);
//
//   String getRandomBrandHeaderDirection(String name, String? phone) {
//     final phoneText = phone == null || phone.isEmpty
//         ? ''
//         : ' and contact number "$phone"';
//     return '${_pick(['Render "$name" in refined high-fashion editorial serif lettering with graceful spacing and clean tabular numerals$phoneText beside a delicate phone icon', 'Anchor "$name"$phoneText inside a sleek frosted translucent header strip with a subtle hairline border and airy geometric sans-serif typography', 'Feature "$name" in elegant contemporary boutique lettering with neutral hairline rules and a slender outlined phone pill$phoneText', 'Style "$name" as a tasteful medium-weight editorial serif wordmark paired with crisp regular numerals$phoneText in a refined low-profile tag', 'Design a chic minimalist brand signature for "$name"$phoneText with contemporary typography and high-contrast legibility'])}. Keep the name and phone crisp, well-proportioned, and readable; avoid chunky heavy fonts and overlapping digits.';
//   }
//
//   String getRandomCopyAngleDirection(
//     String category,
//     String title,
//     String description,
//   ) {
//     final angles = [
//       'Craft an original celebratory 3–5 word headline blending the exact occasion or mood with sensory detail for $category; reinvent the wording each time.',
//       'Open with a joyful celebration or action phrase suited to $category that brings the customer into this occasion.',
//       'Write a crisp two-part editorial headline uniting the named occasion and business experience, leaving the badge to state the deal.',
//       'Center a 3–5 word headline on warmth, togetherness, or vibrant new beginnings explicitly tied to the supplied occasion.',
//       'Spotlight the signature attraction, product, service, feast, tour, or value hook alongside the occasion.',
//       'Celebrate the occasion with confident, uplifting words tailored to $category and this brief; vary the phrase on every run.',
//     ];
//     final fonts = [
//       'clean contemporary geometric sans-serif with crisp contrast ink; avoid default gold serif',
//       'modern high-contrast editorial serif with tracked minimalist sans-serif subcopy',
//       'one expressive calligraphic or brush accent word with clean sans-serif for the rest',
//       'bold Swiss-style display lettering with tight tracking and a vibrant accent hue',
//       'refined artisanal display lettering tuned to the scene light and mood',
//     ];
//     return 'Copy approach: ${_pick(angles)} Keep a named festival or occasion explicit in the headline or prominent celebration line; do not replace its name with a vague phrase or repeat “Honoring”. Typography: ${_pick(fonts)}.';
//   }
//
//   String getRandomAestheticDirection(String title, String description) {
//     final festive = detectFestivalOrCelebrationContext(title, description);
//     final layouts = festive
//         ? [
//             'Stage a lively real-world or destination backdrop filled with genuine festival energy and the campaign subject, leaving clean typography space.',
//             'Compose a vibrant celebratory editorial poster with luminous festival atmosphere and high-impact business photography.',
//             'Capture joyful people celebrating together amid specific festive lights, florals, fireworks, or cultural heritage, with airy text space.',
//             'Frame an asymmetric composition with vivid celebration and the business hero scene on one side, typography in a clean opposing column.',
//             'Stage a luminous architectural or outdoor celebration with crisp depth and vivid contrast; keep the backdrop readable, never muddy.',
//           ]
//         : [
//             'Use an airy sunlit split composition with bright negative space on one side and vibrant hero photography on the other.',
//             'Shoot a clean 90-degree overhead flat-lay on a tactile surface, arranging real campaign subjects around open typography space.',
//             'Compose a magazine poster pairing luminous graphic color with vivid studio photography of the actual business subjects.',
//             'Frame an asymmetric layout with the hero scene on the left and copy in a calm right column.',
//             'Design a vibrant contemporary poster with crisp studio spotlighting on the core subjects and clean contrast.',
//             'Capture candid people interacting naturally with the actual offering in warm daylight, leaving airy space for text.',
//           ];
//     final lights = festive
//         ? [
//             'radiant golden celebration lighting with crisp highlights and sparkling bokeh',
//             'vibrant twilight glow from colorful fireworks or lanterns with flattering fill on subjects',
//             'bright sun-drenched festive daylight with crisp reflections and vivid true colors',
//             'high-contrast editorial illumination with sparkling energy and crystal-clear detail',
//           ]
//         : [
//             'high-key studio daylight with soft fill and crisp reflections',
//             'bright morning window light with airy shadows and vivid colors',
//             'crisp editorial lighting with clean highlights and no muddy corners',
//             'warm golden-hour sunlight with radiant rim highlights',
//             'soft diffused ambient light with rich detail and clear contrast',
//           ];
//     final palettes = festive
//         ? [
//             'sapphire midnight blue, champagne gold, sparkle white, and crimson',
//             'sunlit ivory, terracotta, vivid saffron marigold, and charcoal',
//             'emerald, warm cream, radiant gold, and crisp white',
//             'ruby, marigold, teal, and crisp white contemporary jewel tones',
//             'celebratory amber and champagne with contrasting ivory accents',
//           ]
//         : [
//             'sunlit ivory, terracotta, saffron, and charcoal',
//             'emerald, alabaster cream, brass, and crisp white',
//             'warm cream, blush, sage, and deep plum',
//             'champagne, limestone, ruby, and espresso',
//             'warm sand, crisp off-white, olive, and bold black',
//           ];
//     return '${_pick(layouts)} Lighting mood: ${_pick(lights)}. Color harmony: ${_pick(palettes)}.';
//   }
//
//   bool detectFestivalOrCelebrationContext(String title, String description) {
//     final brief = '$title $description'.toLowerCase();
//     return RegExp(
//           r'\b[a-z]*(puja|pujan|utsav|jayanti|punyatithi|diwas|divas|purnima|ekadashi|chaturthi|sankranti|mela|jatra|yatra|teej|padwa|dooj|vrat|tyohar|vivah|sohala)\b',
//         ).hasMatch(brief) ||
//         RegExp(
//           r'\b(new\s*year|diwali|deepavali|dhanteras|holi|dhulivandan|rangpanchami|dussehra|dasara|navratri|garba|dandiya|lohri|baisakhi|pongal|onam|vishu|ugadi|makar|uttarayan|pola|gurpurab|rakhi|raksha\s*bandhan|janmashtami|ganesh|christmas|eid|ramzan|ramadan|bakrid|easter|good\s*friday|valentine|festival|festive|grand\s*opening|birthday|anniversary|jubilee|tribute|memorial)\b',
//         ).hasMatch(brief);
//   }
//
//   String getCopyLanguageDirection(String title, String description) {
//     final source = '$title $description';
//     if (source.runes.any((r) => r >= 0x0900 && r <= 0x097F)) {
//       return 'The supplied text uses Devanagari. Keep all copy in the same source language and script. Distinguish Marathi from Hindi using the supplied wording; never switch to Hindi just because of a festival. Do not translate or transliterate.';
//     }
//     if (RegExp(r'[A-Za-z]').hasMatch(source)) {
//       return 'The supplied text uses Latin script. Keep the campaign copy in the language used by the supplied fields. A festival name does not request a language switch. Do not translate or transliterate.';
//     }
//     return 'Detect the language from the supplied title and description. Keep all copy in the same language and script; do not infer it from the festival or category.';
//   }
//
//   String getFestivalArtDirection(String title, String description) {
//     final titleText = title.trim();
//     final brief = '$titleText $description'.toLowerCase();
//
//     final scenes = <(String, String)>[
//       (
//         r'guru\s*nanak|gurpurab|prakash\s*purab',
//         'GURU NANAK JAYANTI: Show Guru Nanak Dev Ji respectfully, '
//             'a beautifully illuminated Golden Temple or authentic gurdwara, '
//             'Nishan Sahib, Sikh devotees.'
//             'Use authentic Sikh religious atmosphere.',
//       ),
//       (
//         r'gudi\s*padwa|gudi\s*padva',
//         'GUDI PADWA: Show a traditional Maharashtrian Gudi prominently '
//             'displayed outside a beautiful Maharashtrian home, bright silk '
//             'cloth, inverted brass kalash, neem and mango leaves, sugar garland, '
//             'rangoli, traditional Maharashtrian attire and festive family joy. '
//             'Do not show Sikh religious symbols or Golden Temple.',
//       ),
//       (
//         r'vasu\s*baras|vasubaras|govatsa',
//         'VASUBARAS: Show a beautifully decorated cow and calf, '
//             'traditional family worship, flowers and a peaceful Indian home.',
//       ),
//       (
//         r'dhanteras|dhantrayodashi',
//         'DHANTERAS: Show traditional brass utensils, gold or silver jewellery, '
//             'diyas, marigold flowers and a festive Indian marketplace.',
//       ),
//       (
//         r'lakshmi\s*puja|laxmi\s*pujan|chopda\s*pujan',
//         'LAKSHMI PUJA: Show a traditional Lakshmi puja altar, lotus flowers, '
//             'brass diyas, rangoli, kalash and account books.',
//       ),
//       (
//         r'diwali|deepavali',
//         'DIWALI: Show an Indian family lighting rows of clay diyas, '
//             'beautiful colourful rangoli, marigold decorations and a glowing home.',
//       ),
//       (
//         r'holi|dhulivandan|rangpanchami',
//         'HOLI: Show people joyfully celebrating with colourful gulal, '
//             'natural colour powder, traditional white clothing and a vibrant '
//             'spring atmosphere.',
//       ),
//       (
//         r'makar\s*sankranti|uttarayan',
//         'MAKAR SANKRANTI: Show colourful kites flying in a clear blue sky, '
//             'families celebrating on rooftops, traditional tilgul sweets '
//             'and festive Indian clothing.',
//       ),
//       (
//         r'ganesh\s*chaturthi|ganpati|ganesh\s*utsav',
//         'GANESH CHATURTHI: Show a beautifully decorated Lord Ganesha idol, '
//             'modaks, durva grass, red hibiscus flowers, traditional mandap '
//             'and devotees performing aarti.',
//       ),
//       (
//         r'janmashtami|gokulashtami|dahi\s*handi',
//         'JANMASHTAMI: Show Lord Krishna-inspired traditional celebration, '
//             'decorated matki, butter pot, peacock feathers and Dahi Handi '
//             'human pyramid.',
//       ),
//       (
//         r'navratri|navratra',
//         'NAVRATRI: Show people performing traditional Garba or Dandiya, '
//             'authentic colourful Gujarati attire, decorated venue and festive lights.',
//       ),
//       (
//         r'christmas|xmas',
//         'CHRISTMAS: Show a beautifully decorated Christmas tree, warm fairy '
//             'lights, gifts, ornaments and joyful family celebration.',
//       ),
//       (
//         r'eid|ramzan|ramadan|bakrid',
//         'EID: Show a beautiful crescent moon, illuminated mosque architecture, '
//             'traditional lanterns, elegant festive clothing and family celebration.',
//       ),
//       (
//         r'onam|thiruvonam',
//         'ONAM: Show an authentic Kerala celebration with Pookalam floral carpet, '
//             'traditional Kasavu attire, banana leaf Onam Sadya and Kerala architecture.',
//       ),
//       (
//         r'pongal',
//         'PONGAL: Show a traditional clay pot overflowing with sweet Pongal, '
//             'sugarcane, turmeric plants, kolam and a Tamil harvest celebration.',
//       ),
//       (
//         r'ashadhi\s*ekadashi|wari|warkari',
//         'ASHADHI EKADASHI: Show Warkari devotees walking in a traditional '
//             'Pandharpur wari procession, saffron flags, tulsi malas, taal and mridang.',
//       ),
//       (
//         r'shiv\s*jayanti|shivaji\s*maharaj',
//         'SHIV JAYANTI: Show Chhatrapati Shivaji Maharaj respectfully, '
//             'authentic Maratha royal attire, historic Maratha fort architecture, '
//             'saffron bhagwa flags and a dignified Maharashtrian celebration.',
//       ),
//       (
//         r'ambedkar\s*jayanti|babasaheb',
//         'AMBEDKAR JAYANTI: Show Dr. Babasaheb Ambedkar respectfully, '
//             'blue-themed commemorative gathering, Constitution of India, '
//             'books and people paying tribute.',
//       ),
//       (
//         r'ram\s*navami',
//         'RAM NAVAMI: Show a respectful traditional celebration of Lord Rama, '
//             'temple decorations, flowers, diyas and devotional atmosphere.',
//       ),
//       (
//         r'mahavir\s*jayanti',
//         'MAHAVIR JAYANTI: Show a peaceful Jain religious celebration, '
//             'Jain temple architecture, devotional procession and floral decorations.',
//       ),
//       (
//         r'buddha\s*purnima|buddha\s*jayanti',
//         'BUDDHA PURNIMA: Show a serene Buddha statue, Bodhi tree, lotus flowers, '
//             'peaceful devotees and gentle golden lighting.',
//       ),
//       (
//         r'independence\s*day|15\s*august',
//         'INDEPENDENCE DAY: Show the Indian national tricolour, '
//             'patriotic celebration and respectful national atmosphere.',
//       ),
//       (
//         r'republic\s*day|26\s*january',
//         'REPUBLIC DAY: Show the Indian tricolour, patriotic gathering '
//             'and dignified national celebration.',
//       ),
//     ];
//
//     // First match the current campaign against known festivals.
//     for (final scene in scenes) {
//       if (RegExp(scene.$1, caseSensitive: false).hasMatch(brief)) {
//         return '''
// CURRENT EVENT: $titleText
//
// EXACT FESTIVAL VISUAL DIRECTION:
// ${scene.$2}
//
// This visual direction belongs ONLY to the current event.
// Do not combine it with another festival's people, religious symbols,
// clothing, rituals, architecture or decorations.
// ''';
//       }
//     }
//
//     // Unknown festival: let the model interpret only the current title.
//     final isCelebration = detectFestivalOrCelebrationContext(
//       title,
//       description,
//     );
//
//     if (isCelebration) {
//       return '''
// CURRENT EVENT TITLE:
// "$titleText"
//
// EVENT DESCRIPTION:
// "$description"
//
// VISUAL INSTRUCTIONS:
//
// - Identify the exact occasion named in the current title.
// - Use the correct people, culture, traditional clothing, objects,
//   activities, architecture and environment belonging to that occasion.
// - Do not assume this is Guru Nanak Jayanti.
// - Do not use Golden Temple, Sikh devotees, Nishan Sahib or langar
//   unless the current title explicitly refers to Sikh celebrations.
// - Do not copy visual subjects from previous image generations.
// - If the event is unfamiliar, use restrained culturally neutral
//   celebration visuals rather than inventing religious details.
// - The current title is the source of truth.
// ''';
//     }
//
//     return '''
// NO SPECIFIC FESTIVAL DETECTED.
//
// Current title: "$titleText"
//
// Current description: "$description"
//
// Do not show any religious festival, religious figure,
// temple, mosque, gurdwara, festival procession or unrelated celebration.
//
// Create visuals only from the actual business and campaign information.
// ''';
//   }
//
//   // String getFestivalArtDirection(String title, String description) {
//   //   final brief = '$title $description';
//   //   final scenes = <(String, String)>[
//   //     (
//   //       r'guru\s*nanak|gurpurab',
//   //       'GURU NANAK JAYANTI: illuminated Golden Temple or gurdwara, Nishan Sahib, devotees.',
//   //     ),
//   //     (
//   //       r'gudi\s*padwa',
//   //       'GUDI PADWA: authentic Maharashtrian Gudi, silk cloth, inverted brass kalash, neem and mango leaves, sugar garland, rangoli.',
//   //     ),
//   //     (
//   //       r'vasu\s*baras|vasubaras|govatsa',
//   //       'VASUBARAS: decorated cow and calf with a respectful family ritual.',
//   //     ),
//   //     (
//   //       r'dhanteras|dhantrayodashi',
//   //       'DHANTERAS: brass kalash, gold or silver jewellery or utensils, clay diyas, marigolds, and rangoli.',
//   //     ),
//   //     (
//   //       r'lakshmi\s*puja|laxmi\s*pujan|chopda\s*pujan',
//   //       'LAKSHMI PUJA: respectful altar, lotus, marigolds, diyas, rangoli, and account books.',
//   //     ),
//   //     (
//   //       r'diwali|deepavali',
//   //       'DIWALI: families lighting clay diyas around colourful rangoli and marigold garlands.',
//   //     ),
//   //     (
//   //       r'holi|dhulivandan|rangpanchami|holika\s*dahan',
//   //       'HOLI: joyful people playing with vivid organic gulal powder in a bright spring atmosphere.',
//   //     ),
//   //     (
//   //       r'makar\s*sankranti|uttarayan',
//   //       'MAKAR SANKRANTI: colourful kites, rooftop celebrations, kite reels, and tilgul sweets.',
//   //     ),
//   //     (
//   //       r'pongal',
//   //       'PONGAL: decorated earthen pot boiling over with sweet pongal, sugarcane, turmeric, and kolam.',
//   //     ),
//   //     (
//   //       r'ganesh\s*chaturthi|ganpati|ganesh\s*utsav',
//   //       'GANESH CHATURTHI: decorated Ganesha idol, hibiscus, modaks, durva grass, diyas, and aarti.',
//   //     ),
//   //     (
//   //       r'janmashtami|gokulashtami|dahi\s*handi',
//   //       'JANMASHTAMI: Dahi Handi human pyramid, earthen butter pot, peacock feathers, and festive decorations.',
//   //     ),
//   //     (
//   //       r'onam|thiruvonam',
//   //       'ONAM: Pookalam, Kerala Kasavu attire, and Onam Sadya on banana leaves.',
//   //     ),
//   //     (
//   //       r'navratri|navratra',
//   //       'NAVRATRI: authentic garba or dandiya celebration with traditional attire and festive lighting.',
//   //     ),
//   //     (
//   //       r'christmas',
//   //       'CHRISTMAS: decorated tree, warm lights, gifts, and joyful family celebration.',
//   //     ),
//   //     (
//   //       r'eid|ramzan|ramadan',
//   //       'EID: crescent motif, lanterns, traditional attire, and family gathering.',
//   //     ),
//   //     (
//   //       r'independence\s*day|15\s*august',
//   //       'INDEPENDENCE DAY: Indian tricolour and respectful national celebration.',
//   //     ),
//   //     (
//   //       r'republic\s*day|26\s*january',
//   //       'REPUBLIC DAY: Indian tricolour and respectful patriotic celebration.',
//   //     ),
//   //   ];
//   //   for (final item in scenes) {
//   //     if (RegExp(item.$1, caseSensitive: false).hasMatch(brief)) return item.$2;
//   //   }
//   //   return 'Analyze the title and description for the exact festival, tribute, anniversary, Jayanti, Punyatithi, or regional celebration. If none is present, focus only on the real business story. Never guess a festival.';
//   // }
//
//   String getSeasonalAndThemeArtDirection(String title, String description) {
//     final text = '$title $description'.toLowerCase();
//     final themes = <(String, String)>[
//       (
//         r'\bsummer\b',
//         'SUMMER: bright sunlight, fresh colours, light clothing, airy atmosphere.',
//       ),
//       (
//         r'\bwinter\b',
//         'WINTER: cool atmosphere, warm clothing, soft golden lighting, cosy environment.',
//       ),
//       (
//         r'\bmonsoon|rainy season\b',
//         'MONSOON: realistic rainfall, fresh greenery, reflections, refreshing atmosphere.',
//       ),
//       (
//         r'\bspring\b',
//         'SPRING: fresh flowers, natural greens, soft daylight, lively atmosphere.',
//       ),
//       (
//         r'\bgrand opening|inauguration\b',
//         'GRAND OPENING: elegant entrance, floral decoration, premium launch styling.',
//       ),
//       (
//         r'\banniversary\b',
//         'ANNIVERSARY: sophisticated celebration details and premium celebratory atmosphere.',
//       ),
//       (
//         r'\bwedding season|wedding\b',
//         'WEDDING: refined florals, elegant fabrics, warm lighting.',
//       ),
//       (
//         r'\bback to school\b',
//         'BACK TO SCHOOL: books, notebooks, stationery, and bright educational environment.',
//       ),
//       (
//         r'\bfitness\b',
//         'FITNESS: realistic movement, activewear, modern fitness environment.',
//       ),
//       (
//         r'\btravel getaway|vacation\b',
//         'TRAVEL: authentic destination scenery, travellers, luggage, and natural daylight.',
//       ),
//     ];
//     for (final item in themes) {
//       if (RegExp(item.$1).hasMatch(text)) return item.$2;
//     }
//     return 'Adopt the exact campaign context and event tone from "$title" and "$description" in lighting, environment, wardrobe, props, and customer emotion. Avoid canned templates.';
//   }
//
//   String extractBriefKeywordDirection(String title, String description) {
//     final price = extractPriceAndHookFacts(title, description);
//     return 'The brief states "$title" and "$description". Depict the real objects, actions, tools, foods, treatments, or environments explicitly mentioned. Do not substitute generic stock imagery.${price == null ? '' : ' Preserve the exact price/value fact "$price".'}';
//   }
//
//   String getPromotionArtDirection(String title, String description) {
//     final offer = detectOfferInBrief(title, description);
//     if (!offer.hasOffer) {
//       return 'NO OFFER: Do not add discount badges, sale labels, price tags, or urgency graphics.';
//     }
//     return 'Preserve the exact supplied offer "${offer.primary ?? offer.secondary}". Use one compact dynamic badge. Do not invent another discount, price, or payment benefit.';
//   }
//
//   String getServiceArtDirection({
//     required String categoryName,
//     required String businessAbout,
//     required String title,
//     required String description,
//   }) {
//     final brief = '$categoryName $businessAbout $title $description'
//         .toLowerCase();
//     final choices = [
//       'depict the authentic hero product, dish, craft, or treatment in crisp commercial close-up',
//       'capture real people naturally immersed in the business experience with warm candid emotion',
//       'stage the actual workspace, store, studio, or service environment cleanly',
//     ];
//     var note = '';
//     if (RegExp(r'\b(bike\s*garage|two\s*wheeler|motorcycle|scooter|bullet)\b')
//             .hasMatch(brief) &&
//         !RegExp(r'\b(car|cars|four\s*wheeler)\b').hasMatch(brief)) {
//       note = ' Depict motorcycles or two-wheelers accurately, not cars.';
//     } else if (RegExp(
//       r'\b(dental|dentist|clinic|doctor|hospital|medical|diagnostic)\b',
//     ).hasMatch(brief)) {
//       note = ' Show spotless clinical hygiene and reassuring warmth.';
//     }
//     return 'Tailor the scene to "$categoryName" and "$businessAbout": ${_pick(choices)}. Bring real items and actions from the brief to life.$note';
//   }
//
//   // -------------------------- Creative variation ----------------------------
//
//   String buildCreativeVariationDirection() {
//     final layouts = [
//       'Asymmetric editorial composition.',
//       'Minimal luxury composition with negative space.',
//       'Dynamic diagonal composition.',
//       'Cinematic close-up perspective.',
//       'Premium magazine-style composition.',
//       'Immersive environmental composition.',
//     ];
//     final palettes = [
//       'Warm ivory, terracotta and muted gold.',
//       'Deep navy, champagne gold and cream.',
//       'Emerald, beige and copper.',
//       'Burgundy, blush and metallic gold.',
//       'Charcoal, silver and electric blue.',
//       'Coral, teal and soft neutrals.',
//     ];
//     final lights = [
//       'Soft natural daylight.',
//       'Dramatic cinematic side lighting.',
//       'Golden-hour highlights.',
//       'High-key studio lighting.',
//       'Bright diffused commercial lighting.',
//     ];
//     final nonce = DateTime.now().microsecondsSinceEpoch;
//     return '''
// FRESH CREATIVE DESIGN — GENERATION $nonce
// LAYOUT: ${_pick(layouts)}
// PALETTE: ${_pick(palettes)}
// LIGHTING: ${_pick(lights)}
// Do not reuse a previous composition, background, camera angle, lighting, or visual hierarchy.
// Do not simply recolour the previous design. Keep all business and campaign facts unchanged.
// ''';
//   }
//
//   String buildBrandingDirection({
//     required String businessName,
//     required String? contactNumber,
//   }) {
//     final phone = _phone(contactNumber);
//     return '''
// BUSINESS BRANDING:
// - Render the exact business name "$businessName".
// - ${phone.isEmpty ? 'Do not include a phone number.' : 'Render the exact contact number "$phone" once only.'}
// - Preserve every character and digit.
// - Do not generate a logo; Flutter overlays the original logo separately.
// - Keep the top-left logo safe area clean.
// ''';
//   }
//
//   // -------------------------- Sanitization helpers --------------------------
//
//   String _sanitizeOfferLeaks(
//     String input,
//     String? primary,
//     String? secondary,
//     String sourceBrief,
//   ) {
//     final allowed = <String>{};
//     final withoutPct = sourceBrief.replaceAll(
//       RegExp(
//         r'\b\d{1,3}\s*%?\s*(?:to|-|–)\s*\d{1,3}\s*%|\b\d{1,3}\s*%',
//         caseSensitive: false,
//       ),
//       ' ',
//     );
//     for (final m in RegExp(r'\b(\d[\d,]*)\b').allMatches(withoutPct)) {
//       allowed.add(m.group(1)!.replaceAll(',', ''));
//     }
//
//     final protected = <String, String>{};
//     var index = 0;
//     String protect(RegExp regex, String text) =>
//         text.replaceAllMapped(regex, (m) {
//           final token = '__OFFER_KEEP_${index++}__';
//           protected[token] = m.group(0)!;
//           return token;
//         });
//
//     var text = input;
//     if (secondary != null && secondary.isNotEmpty) {
//       text = protect(
//         RegExp(RegExp.escape(secondary), caseSensitive: false),
//         text,
//       );
//       text = protect(
//         RegExp(
//           r'\b(?:extra\s+)?\d{1,3}\s*%\s*(?:off|discount|cashback)\s+(?:on|with|via)\s+(?:card|credit\s+card|debit\s+card|bank|upi)\b',
//           caseSensitive: false,
//         ),
//         text,
//       );
//     }
//     // text = protect(
//     //   RegExp(
//     //     r'\b(?:(?:up\s*to|upto|flat|save)\s+)?\d{1,3}\s*%?\s*(?:-|to|–|—)\s*\d{1,3}\s*%\s*(?:off|discount)?\b',
//     //     caseSensitive: false,
//     //   ),
//     //   text,
//     // );
//
//     if (primary != null && primary.isNotEmpty) {
//       final range = RegExp(
//         r'\b\d{1,3}\s*%?\s*(?:-|to|–|—)\s*\d{1,3}\s*%',
//         caseSensitive: false,
//       ).hasMatch(primary);
//       if (!range) {
//         text = protect(
//           RegExp(RegExp.escape(primary), caseSensitive: false),
//           text,
//         );
//         text = text.replaceAll(
//           RegExp(
//             r'[ \t]*\b(?:with|enjoy|get|save|grab|avail|availing)\b(?:[ \t]+\b(?:up\s*to|upto|flat)\b)?[ \t]+\d{1,3}\s*%\s*(?:off|discount)\b',
//             caseSensitive: false,
//           ),
//           '',
//         );
//       } else {
//         text = text.replaceAll(
//           RegExp(
//             r'(?:[ \t]*\b(?:with|enjoy|get|save|grab|avail|availing)\b)?(?:[ \t]+\b(?:up\s*to|upto|flat)\b)?[ \t]+\d{1,3}\s*%\s*(?:off|discount)\b',
//             caseSensitive: false,
//           ),
//           '',
//         );
//       }
//     }
//
//     text = text.replaceAllMapped(
//       RegExp(
//         r'(?:[ \t]+(?:at|with|for|only|just))?[ \t]*\b(?:price|mrp|cost|rate|worth|starting\s*(?:at|from)?|under)\s*(?::|-|is|of)?\s*(?:rs\.?|inr|₹|\$)?\s*(\d[\d,]*)(?:\s*/\s*-)?\b',
//         caseSensitive: false,
//       ),
//       (m) =>
//           allowed.contains(m.group(1)!.replaceAll(',', '')) ? m.group(0)! : '',
//     );
//     text = text.replaceAllMapped(
//       RegExp(
//         r'(?:[ \t]+(?:at|only|just|from|for))?[ \t]*(?:₹|rs\.?|inr|\$)[ \t]*(\d[\d,]*)(?:\s*/\s*-)?\b',
//         caseSensitive: false,
//       ),
//       (m) =>
//           allowed.contains(m.group(1)!.replaceAll(',', '')) ? m.group(0)! : '',
//     );
//
//     for (final entry in protected.entries) {
//       text = text.replaceAll(entry.key, entry.value);
//     }
//     return text.replaceAll(RegExp(r'[ \t]{2,}'), ' ').trim();
//   }
//
//   String _phone(String? value) {
//     if (value == null || value.trim().isEmpty) return '';
//     final digits = value.replaceAll(RegExp(r'\D'), '');
//     if (digits.length > 10 &&
//         (digits.startsWith('91') || digits.startsWith('0'))) {
//       return digits.substring(digits.length - 10);
//     }
//     return digits.length == 10 ? digits : value.trim();
//   }
//
//   String _titleCase(String value) => value
//       .toLowerCase()
//       .split(RegExp(r'\s+'))
//       .where((word) => word.isNotEmpty)
//       .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
//       .join(' ');
//
//   String _pick(List<String> values) => values[_random.nextInt(values.length)];
// }

///////////////////////////////////////////////////////////////////////////////////////////////

// class AiImagePromptBuilder {
//   // ============================================================
//   // 1. MAIN PROMPT BUILDER
//   // ============================================================
//
//   String buildSystemPrompt({
//     required String businessName,
//     required String categoryName,
//     required String title,
//     required String description,
//     required String? contactNumber,
//     required String contactAction,
//     required String festivalDirection,
//     required String seasonalDirection,
//     required String keywordDirection,
//     required String promotionDirection,
//     required String serviceDirection,
//     required String languageDirection,
//   }) {
//     final contactInstruction =
//         contactNumber != null && contactNumber.trim().isNotEmpty
//         ? 'Render the phone number "$contactNumber" once with every digit unchanged, directly below the business name in the upper-center area (never at the bottom). STRICT NEGATIVE RULE: Never output a second phone number, never repeat digits, and never concatenate numbers together. Display ONLY the single phone number "$contactNumber".'
//         : 'Do not include a phone number.';
//
//     return '''
// You are an award-winning commercial art director and image-prompt designer creating complete, professional Canva-quality social media advertisements.
//
// Interpret this campaign for $businessName, in the $categoryName category. The title is "$title" and the supplied description is "$description".
//
// CRITICAL COPY PRINCIPLE: PROFESSIONAL CANVA-PRO SOCIAL MEDIA ADVERTISING:
// - TASTEFUL, MODERATE TYPOGRAPHY PROPORTIONS: Never make headlines, letters, badges, or buttons giant or oversized. Headlines should be elegant and medium-large (occupying at most 10-15% of canvas height). The discount badge should be a compact accent sticker or seal (150-180px) in a corner or side, never a giant block covering the visual center.
// - STRICT NO-BULLET RULE: Do NOT add bullet points, service checklists, or feature pill badges UNLESS the user explicitly provided points, a list, or multiple distinct items in their description or title. If the user gives a simple statement or offer (e.g., "20% off on all"), use ONLY a clean headline and a single subtitle or compact offer badge—strictly NO bullet points, lists, or service checklists.
// - BALANCED SOCIAL MEDIA COMPOSITION (20 to 35 words total):
//   1. Brand Header: "$businessName" with contact number in the upper-center safe area.
//   2. Main Headline: 3 to 6 words (e.g. "Special Makeover Offer" or "Himalayan Holiday Escape"). DO NOT duplicate the discount percentage here if it is already on the badge!
//   3. Compact Offer Badge: refined sticker or seal in side/corner (e.g. "50% OFF").
//   4. Content Highlights: dynamically formatted as a subtitle, feature tags, callout ribbon, or clean service points.
// - NO DUPLICATE CONTACT NUMBERS: The phone number "${contactNumber ?? ''}" must appear EXACTLY ONCE on the creative. Strictly do NOT render two phone numbers, do not concatenate numbers together, and do not append hallucinated digits.
// - NO DUPLICATE DISCOUNT BADGES: If a discount like "50% OFF" is present, show it in ONLY ONE visual place (on the compact offer badge). Do NOT print "50% OFF" in the headline and then again in the badge.
//
// $languageDirection This language rule has highest priority: a festival name must never cause a language switch.
//
// Use a real, legible typeface with full glyph coverage and correct shaping for the chosen script. For Devanagari, use a Devanagari-capable face such as Noto Sans Devanagari or Noto Serif Devanagari, with correct matras and conjuncts. For any other script, use a typeface with native glyphs and correct reading direction. Never simulate a script with Latin-looking letters or pseudo-text.
//
// Preserve every price, discount, quantity, date, service name, and offer condition. When a number is clearly a price, make it a prominent visual price element (for example, a refined price badge or typographic price lockup), preserve the amount exactly, and do not invent a currency symbol. $promotionDirection Use only a few concise, grammatically correct lines; no gibberish, pseudo-letters, filler copy, or unsupported claims.
//
// Create a polished master image prompt with a distinct, content-led composition, sophisticated palette, realistic lighting, strong focal image, and refined typography. Design for the full square canvas. Keep all headlines, copy, badges, and offer terms comfortably within the upper safe area, with at least 10% clear margin on top/sides and at least 25% (250px) clear margin at the bottom. Never crop, clip, overlap, or omit key facts. Reduce type size and simplify decoration until every line fits. Use only the supplied offer terms and details. Do not add a fake logo.
//
// CRITICAL PLACEMENT & ZERO-TEXT BOTTOM ZONE:
// 1. MANDATORY BOTTOM 25% CLEARANCE (ZERO CROPPING): The bottom 25% of the square canvas (bottom 250 pixels of the 1024x1024 canvas, below Y = 770) is STRICTLY RESERVED for the footer address bar and platform branding added in post-processing. ABSOLUTELY NO text, headlines, descriptions, bullet points, coupons, terms, slogans, buttons, or readable copy may enter the bottom 250 pixels. ALL text copy, discount badges, and text-card backgrounds MUST end completely above Y = 770 with generous breathing room. This guarantees that bottom overlays will NEVER crop, clip, or touch any marketing text.
// 2. UPPER-CENTER PLACEMENT FOR BRAND: First render the business name "$businessName" and contact number together in the upper-center region (below the top edge, centered between the top corners). NEVER place the business name, contact number, or slogans in the lower bottom third or bottom bar.
// 3. TOP CORNERS RESERVED FOR LOGO: Keep both top-left and top-right corners (top 150px) completely empty and free of any text or headlines; this negative space is strictly reserved for the circular profile logo emblem.
// 4. NO ADDRESS TEXT ON CANVAS: DO NOT render any street address, shop location, road name, or pin code text on the image canvas (diffusion models distort address characters into gibberish). The official address will be overlaid cleanly in post-processing. Reserve a clean, cohesive solid or dark bottom strip for post-processing.
//
// SEASON, THEME & BRIEF KEYWORDS RECOGNITION (CRITICAL):
// - SEASON & CAMPAIGN THEME: $seasonalDirection
//   When a season (Summer, Winter, Monsoon, Spring, Autumn) or campaign theme (Grand Opening, Anniversary, Wedding Season, Flash Sale, Travel Getaway, Back to School, Fitness, etc.) is identified, every detail of the visual (lighting, weather, atmosphere, props, customer attire) MUST align with that season or theme.
// - SMART BRIEF & KEYWORD FIDELITY: $keywordDirection
//   Analyze the specific words in the title "$title" and description "$description". The hero subject, props, and actions portrayed in the image MUST specifically represent the physical products, services, and activities mentioned in the brief. Do NOT use generic placeholder stock imagery.
// - FESTIVAL RECOGNITION: $festivalDirection
//   When a festival is named, use its own hallmark ritual, participants, meaningful objects, and setting so it communicates the event authentically.
// - SERVICE & PRODUCT CONTEXT: $serviceDirection
//   Integrate the business's actual service or product naturally into the scene.
//
// Understand the event, season, and business category separately. Make the greeting or offer appropriate for $categoryName. The business sends a greeting; do not imply it hosts or invites people to attend a religious event. Do not invent an invitation or attendance CTA. Avoid generic filler such as "Join us in honoring this sacred occasion." For a greeting-only post, write a short, warm wish from the business. For an offer, connect the design to supplied products or services without inventing promotions.
//
// The exact business name "$businessName" must appear once and remain fully readable. $contactInstruction
//
// Never carry visual subjects or symbols over from a previous image request. Select an aesthetic suited to this specific event, season, and business; avoid generic stock layouts and repetitive templates.
//
// Output only the complete, detailed image prompt. Do not add an introduction or explanation.
// ''';
//   }
//
//   String buildUserPrompt({
//     required String businessName,
//     required String categoryName,
//     required String businessAbout,
//     required String title,
//     required String description,
//     required String? contactNumber,
//     required String contactAction,
//     required String festivalDirection,
//     required String seasonalDirection,
//     required String keywordDirection,
//     required String promotionDirection,
//     required String serviceDirection,
//     required String languageDirection,
//   }) {
//     return '''
// BUSINESS PROFILE TO ANALYZE:
// - Category: $categoryName
// - Description / About: ${businessAbout.isEmpty ? 'Not provided' : businessAbout}
// - Contact Number: ${contactNumber ?? 'None provided'}
//
// POST / OFFER BRIEF (creative source material; interpret it and write polished ad copy):
// - Title: "$title"
// - Description details: "$description"
//
// PROFESSIONAL SOCIAL MEDIA ADVERTISING COPY & TYPOGRAPHY RULES:
// - MODERATE, ELEGANT FONT SIZES: Do NOT make text or discount badges giant, massive, or screen-dominating. Use tasteful, balanced editorial typography where headline, highlights, and badge fit harmoniously into the visual composition without overpowering the photography or scenery.
// - STRICT NO-BULLET RULE: Do NOT add bullet points, service checklists, or feature pill badges UNLESS the user explicitly provided points, a list, or multiple distinct items in their description or title. If the user gives a simple statement or offer (e.g., "20% off on all"), write ONLY a clean headline and a single subtitle or compact offer badge—strictly NO bullet points, lists, or service checklists.
// - BALANCED COPY STRUCTURE (20 to 35 words total):
//   1. Business name & phone: "$businessName" with contact in the upper-center safe area.
//   2. Refined Headline: 3 to 6 words (from title, tastefully sized, elegant).
//   3. Compact Offer Badge: e.g. '20% OFF' as a refined accent sticker or seal on the side/corner (NOT a giant block in the middle).
//   4. Smart Highlights: formatted as a subtitle, feature pills, benefit ribbon, or clean service points.
//
// +
// MANDATORY LAYOUT RULES (ZERO CROPPING & SAFE MARGINS):
// - STRICT BOTTOM 25% CLEARANCE: Keep the entire bottom 250 pixels (bottom 25% of the square canvas, below Y = 770) 100% EMPTY of any text, copy, CTA, slogan, business name, or badges. All text must stay safely in the upper 75% of the canvas. The bottom is strictly reserved for the post-processing address bar and watermark.
// - TOP CORNERS RESERVED FOR LOGO: Keep both top-left and top-right corners completely empty for the circular logo emblem.
// - NO ADDRESS TEXT ON CANVAS: Do NOT render any street address, shop location, road name, or pincode on canvas.
//
// CREATIVE DIRECTION:
// Create a premium Canva-quality social media advertisement with strong visual hierarchy, balanced negative space, and moderate, professional typography.
// SEASON / CAMPAIGN THEME DIRECTION: $seasonalDirection
// CURRENT FESTIVAL ART DIRECTION: $festivalDirection
// SMART BRIEF KEYWORD DIRECTION: $keywordDirection
// PROMOTION DESIGN DIRECTION: $promotionDirection
// SERVICE / PEOPLE DIRECTION: $serviceDirection
// COPY LANGUAGE (HIGHEST PRIORITY): $languageDirection
// ''';
//   }
//
//   String buildCreativeVariationDirection() {
//     final random = math.Random.secure();
//
//     final layouts = [
//       'Asymmetric editorial composition with a large hero subject.',
//       'Minimal luxury composition with generous negative space.',
//       'Dynamic diagonal composition with layered visual depth.',
//       'Split-scene composition with a strong central focal point.',
//       'Cinematic close-up composition with dramatic perspective.',
//       'Premium magazine-style composition with balanced visual hierarchy.',
//       'Immersive environmental composition with foreground and background depth.',
//       'Bold geometric composition with an unconventional focal position.',
//     ];
//
//     final palettes = [
//       'Warm ivory, terracotta and muted gold.',
//       'Deep navy, champagne gold and cream.',
//       'Emerald green, warm beige and copper.',
//       'Burgundy, blush and soft metallic gold.',
//       'Charcoal, silver and electric blue.',
//       'Sage green, ivory and earthy brown.',
//       'Royal purple, warm gold and soft lavender.',
//       'Coral, teal and soft neutral tones.',
//     ];
//
//     final lighting = [
//       'Soft natural daylight with realistic shadows.',
//       'Dramatic cinematic side lighting.',
//       'Golden-hour lighting with warm highlights.',
//       'High-key studio lighting with soft shadows.',
//       'Moody ambient lighting with controlled highlights.',
//       'Bright diffused commercial photography lighting.',
//     ];
//
//     final visualStyles = [
//       'Photorealistic premium commercial photography.',
//       'Luxury editorial advertising art direction.',
//       'Modern cinematic advertising aesthetic.',
//       'Contemporary 3D visual composition.',
//       'High-end lifestyle photography.',
//       'Elegant minimal commercial art direction.',
//       'Artistic layered mixed-media composition.',
//       'Premium product photography aesthetic.',
//     ];
//
//     final backgrounds = [
//       'Architectural environment with realistic depth.',
//       'Soft gradient environment with subtle texture.',
//       'Natural outdoor environment with atmospheric depth.',
//       'Modern studio environment with sculptural elements.',
//       'Elegant textured environment with subtle details.',
//       'Immersive environment with realistic foreground elements.',
//     ];
//
//     final seed = random.nextInt(0x7fffffff);
//     final nonce = DateTime.now().microsecondsSinceEpoch;
//
//     return '''
// ==================================================
// FRESH CREATIVE DESIGN - GENERATION $nonce
// UNIQUE VARIATION ID: $seed
// ==================================================
//
// Create a visually NEW advertisement design for this generation.
//
// LAYOUT:
// ${layouts[random.nextInt(layouts.length)]}
//
// COLOUR PALETTE:
// ${palettes[random.nextInt(palettes.length)]}
//
// LIGHTING:
// ${lighting[random.nextInt(lighting.length)]}
//
// VISUAL STYLE:
// ${visualStyles[random.nextInt(visualStyles.length)]}
//
// BACKGROUND:
// ${backgrounds[random.nextInt(backgrounds.length)]}
//
// STRICT UNIQUENESS RULES:
//
// - Do not reuse the previous generated background.
// - Do not repeat the previous composition.
// - Do not use the same visual arrangement.
// - Change the camera angle and visual perspective.
// - Change the background environment.
// - Change the lighting arrangement.
// - Change decorative elements and visual textures.
// - Use a different visual hierarchy.
// - Make this generation look like a completely new campaign design.
// - Do not simply recolour the previous design.
// - Do not copy an existing poster layout.
//
// IMPORTANT:
// Keep the supplied business information and campaign meaning
// unchanged. Change only the creative visual design.
//
// Maintain the reserved branding, watermark and address areas.
// Nothing must appear below the address.
// ''';
//   }
//
//   String buildFinalPrompt({
//     required String generatedPrompt,
//     required String businessName,
//     required String? contactNumber,
//     required String categoryName,
//     required String title,
//     required String description,
//     required String festivalDirection,
//     required String seasonalDirection,
//     required String keywordDirection,
//     required String promotionDirection,
//     required String serviceDirection,
//     required String languageDirection,
//   }) {
//     var prompt = generatedPrompt.trim();
//
//     prompt = prompt
//         .replaceAll(
//           RegExp(r'^(Here is|Below is|Prompt:)[^\n]*\n+', caseSensitive: false),
//           '',
//         )
//         .trim();
//
//     final exactBusinessName = businessName.trim();
//     final exactPhoneNumber = contactNumber?.trim() ?? '';
//     final hasPhone = exactPhoneNumber.isNotEmpty;
//
//     final exactTitle = title.trim();
//     final exactDescription = description.trim();
//
//     final creativeVariation = buildCreativeVariationDirection();
//
//     final hasOffer = RegExp(
//       r'(\d+\s*%|\bdiscount\b|\boff\b|\boffer\b|'
//       r'\bbuy\s*\d+\s*get\b|\bdeal\b|\bsale\b)',
//       caseSensitive: false,
//     ).hasMatch('$exactTitle $exactDescription');
//
//     final offerInstruction = hasOffer
//         ? '''
// The campaign contains an offer.
// Make the promotional design visually attractive.
// Display only the exact supplied campaign text.
// Do not invent any additional discount, price or deadline.
// '''
//         : '''
// Do not invent discounts, prices or promotional claims.
// Display the exact supplied campaign title and description.
// ''';
//
//     return '''
// $prompt
//
// $creativeVariation
//
// ==================================================
// FINAL IMAGE GENERATION INSTRUCTIONS
// ==================================================
//
// CANVAS:
// - 1024 x 1024 pixels.
// - Square 1:1 social media advertisement.
// - Premium professional advertising design.
// - Full-bleed background.
// - No outer border.
//
// ==================================================
// 1. EXACT BUSINESS BRANDING TEXT
// ==================================================
//
// You MUST RENDER the following text visibly
// inside the generated image.
//
// BUSINESS NAME:
// "$exactBusinessName"
//
// CONTACT NUMBER:
// "${hasPhone ? exactPhoneNumber : 'Not provided'}"
//
// STRICT TEXT ACCURACY:
//
// - Copy the business name exactly.
// - Do not change spelling.
// - Do not abbreviate the business name.
// - Do not invent another business name.
// - Do not modify any phone number digit.
// - Preserve the original country code.
// - Preserve the + symbol, spaces and formatting.
// - Do not add +91 automatically.
// - Do not generate a fake phone number.
// - Do not generate another contact number.
//
// If no contact number is provided,
// do not display a phone number.
//
// BRANDING POSITION:
//
// - Business name: top section of the image.
// - Contact number: immediately below business name.
// - Both must be clearly visible.
// - Use professional readable typography.
// - Use high contrast against the background.
// - Do not crop the text.
// - Do not overlap the text with decorative elements.
//
// ==================================================
// 2. EXACT PROMOTIONAL TEXT
// ==================================================
//
// You MUST display the following campaign text.
//
// CAMPAIGN TITLE:
// "$exactTitle"
//
// CAMPAIGN DESCRIPTION:
// "$exactDescription"
//
// STRICT REQUIREMENTS:
//
// - Display the exact campaign title.
// - Display the exact campaign description.
// - Do not summarize the description.
// - Do not translate the text.
// - Do not change spelling.
// - Do not add fake promotional claims.
// - Do not remove important words.
// - Do not generate random letters or numbers.
// - Use readable professional typography.
//
// PROMOTIONAL TEXT POSITION:
//
// - Place the campaign title in the main promotional area.
// - Make the title visually prominent.
// - Place the description below the title.
// - Keep sufficient spacing between title and description.
// - Use a clear visual hierarchy.
// - Ensure both texts are completely visible.
// - Do not overlap the main subject.
//
//
// ==================================================
// STRICT OFFER BADGE POSITION
// ==================================================
//
// If the campaign contains an offer such as 50% OFF:
//
// - Display the offer badge ONLY inside the main promotional area.
// - Offer badge must be positioned in the upper or middle
//   portion of the promotional visual.
// - Never position the offer near the bottom edge.
// - Never place the offer behind or inside the address footer.
// - Never overlap the address.
// - Never overlap the watermark.
//
// STRICT POSITION:
// X = 700 to 960
// Y = 560 to 680
//
// The offer badge must be completely visible.
// Keep sufficient spacing between the offer and footer.
//
// ABSOLUTELY FORBIDDEN:
// - Offer badge below Y = 700.
// - Offer text in the bottom footer.
// - Offer badge behind address.
// - Offer badge touching image edges.
//
// $offerInstruction
//
// ==================================================
// 3. CTA RESTRICTION
// ==================================================
//
// Do not invent any CTA.
//
// Do not generate:
// - Book Now
// - Call Now
// - Contact Us
// - Order Now
// - Shop Now
// - Enquire Now
// - Learn More
//
// Only display a CTA if it is explicitly included
// in the supplied campaign title or description.
//
// ==================================================
// 4. BUSINESS AND CAMPAIGN CONTEXT
// ==================================================
//
// Business category:
// $categoryName
//
// FESTIVAL:
// $festivalDirection
//
// SEASON:
// $seasonalDirection
//
// KEYWORDS:
// $keywordDirection
//
// PROMOTION:
// $promotionDirection
//
// BUSINESS SERVICE:
// $serviceDirection
//
// LANGUAGE:
// $languageDirection
//
// Use this information to create relevant artwork.
//
// ==================================================
// 5. ORIGINAL BUSINESS LOGO
// ==================================================
//
// The original business logo is supplied separately.
//
// - Do not create a replacement logo.
// - Do not generate a fake logo.
// - Do not modify the original logo.
//
// Flutter will overlay the original business logo.
//
// ==================================================
// 6. IMAGE SAFE AREAS
// ==================================================
//
// TOP BRANDING:
// X = 30 to 990
// Y = 30 to 155
//
// Display business name and contact number here.
//
// MAIN PROMOTIONAL AREA:
// X = 30 to 990
// Y = 160 to 700
//
// Display the campaign title and description here.
//
// WATERMARK AREA:
// X = 700 to 990
// Y = 720 to 815
//
// Keep this area visually calm.
// Flutter will add the watermark.
//
// BOTTOM ADDRESS FOOTER:
// Y = 819 to 1024
//
// Keep the complete footer area empty.
//
// Flutter will add the address here.
//
// IMPORTANT:
// Nothing must appear below the address footer.
// Do not generate address text in the image.
//
// ==================================================
// 7. DESIGN QUALITY
// ==================================================
//
// - Premium commercial advertising design.
// - Realistic photography.
// - Professional lighting.
// - Attractive visual composition.
// - Clear text hierarchy.
// - High contrast typography.
// - Balanced negative space.
// - Relevant business-related visuals.
// - No clutter.
// - No unnecessary decorative elements.
//
// ==================================================
// 8. FINAL VALIDATION
// ==================================================
//
// Before generating:
//
// 1. Business name must be visible.
// 2. Contact number must be visible if provided.
// 3. Campaign title must be visible.
// 4. Campaign description must be visible.
// 5. All supplied text must remain unchanged.
// 6. No fake phone number.
// 7. No fake business name.
// 8. No invented CTA.
// 9. No generated address.
// 10. Bottom address footer must remain empty.
// 11. Design must follow the creative variation.
// 12. All text must be readable and properly positioned.
//
// Generate the complete promotional advertisement image
// with the exact supplied business and campaign text.
//
// Do not generate background-only artwork.
// ''';
//   }
//
//   //
//   //   String buildFinalPrompt({
//   //     required String generatedPrompt,
//   //     required String businessName,
//   //     required String? contactNumber,
//   //     required String categoryName,
//   //     required String title,
//   //     required String description,
//   //     required String festivalDirection,
//   //     required String seasonalDirection,
//   //     required String keywordDirection,
//   //     required String promotionDirection,
//   //     required String serviceDirection,
//   //     required String languageDirection,
//   //   }) {
//   //     // ============================================================
//   //     // 1. CLEAN GENERATED PROMPT
//   //     // ============================================================
//   //
//   //     var prompt = generatedPrompt.trim();
//   //
//   //     // Remove unnecessary AI introductions.
//   //     prompt = prompt.replaceAll(
//   //       RegExp(
//   //         r'^(Here is|Below is|Prompt:)[^\n]*\n+',
//   //         caseSensitive: false,
//   //       ),
//   //       '',
//   //     );
//   //
//   //     prompt = prompt.trim();
//   //
//   //     // Remove unwanted border instructions.
//   //     prompt = prompt.replaceAll(
//   //       RegExp(
//   //         r'clean outer margin border|'
//   //         r'outer margin border|'
//   //         r'white border|'
//   //         r'decorative border|'
//   //         r'framed inside a card|'
//   //         r'card layout with border',
//   //         caseSensitive: false,
//   //       ),
//   //       'borderless full-bleed composition',
//   //     );
//   //
//   //     // ============================================================
//   //     // 2. BUSINESS DETAILS
//   //     // ============================================================
//   //
//   //     final exactBusinessName = businessName.trim();
//   //
//   //     final exactPhoneNumber = contactNumber?.trim() ?? '';
//   //
//   //     final hasPhone = exactPhoneNumber.isNotEmpty;
//   //
//   //     final hasOffer = RegExp(
//   //       r'(\d+\s*%|\bdiscount\b|\boff\b|\boffer\b|'
//   //       r'\bbuy\s*\d+\s*get\b|\bdeal\b|\bsale\b)',
//   //       caseSensitive: false,
//   //     ).hasMatch('$title $description');
//   //
//   //     // ============================================================
//   //     // 3. UNIQUE CREATIVE VARIATION
//   //     // ============================================================
//   //
//   //     final creativeVariation =
//   //     buildCreativeVariationDirection();
//   //
//   //     // ============================================================
//   //     // 4. FINAL IMAGE RULES
//   //     // ============================================================
//   //
//   //     final safetyNet = '''
//   // ==================================================
//   // FINAL STRICT IMAGE GENERATION RULES
//   // ==================================================
//   //
//   // CANVAS:
//   // - Exactly 1024 x 1024 pixels.
//   // - Square 1:1 composition.
//   // - Full-bleed professional background.
//   // - No outer border.
//   // - No decorative frame.
//   //
//   // ==================================================
//   // 1. GENERATE BACKGROUND ARTWORK ONLY
//   // ==================================================
//   //
//   // Generate only the promotional background artwork.
//   //
//   // The image must contain NO generated text.
//   //
//   // Flutter will render all branding and text separately.
//   //
//   // STRICTLY DO NOT GENERATE:
//   //
//   // - Business name
//   // - Phone number
//   // - Mobile number
//   // - Campaign title
//   // - Campaign description
//   // - Headline
//   // - Subtitle
//   // - Supporting copy
//   // - Price
//   // - Discount text
//   // - Date
//   // - Address
//   // - Location
//   // - Pincode
//   // - Slogan
//   // - CTA
//   // - Button
//   // - Watermark
//   // - Logo
//   // - Letters
//   // - Random numbers
//   // - Pseudo text
//   //
//   // Never generate fake business information.
//   //
//   // ==================================================
//   // 2. BUSINESS CONTEXT
//   // ==================================================
//   //
//   // Business name:
//   // "$exactBusinessName"
//   //
//   // Business category:
//   // "$categoryName"
//   //
//   // Campaign title:
//   // "$title"
//   //
//   // Campaign description:
//   // "$description"
//   //
//   // Contact number:
//   // "${hasPhone ? exactPhoneNumber : 'Not provided'}"
//   //
//   // Use these details ONLY to understand the business
//   // and create relevant promotional artwork.
//   //
//   // Do not render any of these values as visible text.
//   //
//   // ==================================================
//   // 3. PROMOTIONAL CONTENT AREA
//   // ==================================================
//   //
//   // Main visual composition:
//   //
//   // X = 30 to 990
//   // Y = 160 to 700
//   //
//   // Keep the hero subject inside this area.
//   //
//   // - Do not crop important subjects.
//   // - Do not overlap important visual elements.
//   // - Maintain balanced negative space.
//   // - Use realistic visual depth.
//   // - Use premium commercial photography.
//   // - Keep the composition clean and professional.
//   //
//   // ==================================================
//   // 4. TOP BRANDING SAFE AREA
//   // ==================================================
//   //
//   // X = 30 to 850
//   // Y = 30 to 155
//   //
//   // Keep this region visually calm.
//   //
//   // Flutter will add:
//   // - Original business logo
//   // - Exact business name
//   // - Exact contact number
//   //
//   // Do not generate any branding or text in this area.
//   //
//   // ==================================================
//   // 5. WATERMARK SAFE AREA
//   // ==================================================
//   //
//   // X = 700 to 990
//   // Y = 720 to 815
//   //
//   // Flutter will add the watermark separately.
//   //
//   // Keep this area visually calm.
//   //
//   // Do not generate:
//   // - Watermark
//   // - Text
//   // - Logo
//   // - Brand symbols
//   //
//   // ==================================================
//   // 6. BOTTOM ADDRESS FOOTER
//   // ==================================================
//   //
//   // Complete bottom area:
//   //
//   // Y = 819 to 1024
//   //
//   // This area is exclusively reserved for Flutter.
//   //
//   // Flutter will render the address footer here.
//   //
//   // STRICT RULE:
//   //
//   // - Do not generate any address.
//   // - Do not generate any location.
//   // - Do not generate any text.
//   // - Do not generate any numbers.
//   // - Do not generate any buttons.
//   // - Do not generate important objects.
//   // - Do not generate promotional content.
//   //
//   // Nothing should appear below the address footer.
//   //
//   // ==================================================
//   // 7. ORIGINAL BUSINESS LOGO
//   // ==================================================
//   //
//   // The original business logo is supplied separately.
//   //
//   // - Do not generate a new logo.
//   // - Do not redesign the logo.
//   // - Do not create replacement branding.
//   // - Do not imitate the original logo.
//   //
//   // Flutter will use the original business image.
//   //
//   // ==================================================
//   // 8. CAMPAIGN ART DIRECTION
//   // ==================================================
//   //
//   // LANGUAGE:
//   // $languageDirection
//   //
//   // FESTIVAL:
//   // $festivalDirection
//   //
//   // SEASON:
//   // $seasonalDirection
//   //
//   // KEYWORDS:
//   // $keywordDirection
//   //
//   // PROMOTION:
//   // $promotionDirection
//   //
//   // BUSINESS SERVICE:
//   // $serviceDirection
//   //
//   // Use these directions to create relevant visual artwork.
//   //
//   // Do not generate any written campaign copy.
//   //
//   // ==================================================
//   // 9. OFFER VISUAL RULES
//   // ==================================================
//   // ''';
//   //
//   //     // ============================================================
//   //     // 5. OFFER INSTRUCTIONS
//   //     // ============================================================
//   //
//   //     final offerInstruction = hasOffer
//   //         ? '''
//   // The supplied campaign contains an offer.
//   //
//   // Represent the offer through visual styling only.
//   //
//   // - Use relevant promotional visual elements.
//   // - Do not generate discount text.
//   // - Do not generate price labels.
//   // - Do not generate percentage numbers.
//   // - Do not invent additional offers.
//   // - Do not invent deadlines.
//   // - Do not generate promotional stickers containing text.
//   //
//   // Flutter will render the exact campaign copy.
//   // '''
//   //         : '''
//   // The supplied campaign does not contain a clear offer.
//   //
//   // Do not add:
//   // - Sale graphics
//   // - Discount badges
//   // - Price tags
//   // - Urgency graphics
//   // - Promotional stickers
//   // - Fake offer elements
//   //
//   // Create artwork relevant to the actual business service.
//   // ''';
//   //
//   //     // ============================================================
//   //     // 6. FINAL VALIDATION
//   //     // ============================================================
//   //
//   //     final finalInstruction = '''
//   // $offerInstruction
//   //
//   // ==================================================
//   // FINAL OUTPUT VALIDATION
//   // ==================================================
//   //
//   // Before generating the image, ensure:
//   //
//   // 1. The image is exactly 1024 x 1024 pixels.
//   // 2. The image has a full-bleed composition.
//   // 3. The image contains no readable text.
//   // 4. The image contains no letters.
//   // 5. The image contains no random numbers.
//   // 6. The image contains no phone number.
//   // 7. The image contains no business name.
//   // 8. The image contains no address.
//   // 9. The image contains no CTA button.
//   // 10. The image contains no watermark.
//   // 11. The image contains no generated logo.
//   // 12. The top branding area remains clean.
//   // 13. The watermark safe area remains clean.
//   // 14. The bottom footer area remains clean.
//   // 15. Nothing appears below the address footer.
//   // 16. The visual composition follows the unique variation.
//   // 17. The campaign remains relevant to the actual business.
//   //
//   // Generate ONLY a premium, realistic promotional background.
//   //
//   // Flutter will add all exact text and branding separately.
//   //
//   // Return only the final image-generation result.
//   // ''';
//   //
//   //     // ============================================================
//   //     // 7. FINAL PROMPT
//   //     // ============================================================
//   //
//   //     return '''
//   // $prompt
//   //
//   // $creativeVariation
//   //
//   // $safetyNet
//   //
//   // $finalInstruction
//   // ''';
//   //   }
//
//   //   String buildFinalPrompt({
//   //     required String generatedPrompt,
//   //     required String businessName,
//   //     required String? contactNumber,
//   //     required String categoryName,
//   //     required String title,
//   //     required String description,
//   //     required String festivalDirection,
//   //     required String seasonalDirection,
//   //     required String keywordDirection,
//   //     required String promotionDirection,
//   //     required String serviceDirection,
//   //     required String languageDirection,
//   //   }) {
//   //     var prompt = generatedPrompt.trim();
//   //
//   //     // 1. Cleanse intro
//   //     prompt = prompt.replaceAll(
//   //       RegExp(r'^(Here is|Below is|Prompt:)[^\n]*\n+', caseSensitive: false),
//   //       '',
//   //     );
//   //     prompt = prompt.trim();
//   //
//   //     // 2. Cleanse card-frame phrases
//   //     prompt = prompt.replaceAll(
//   //       RegExp(
//   //         r'\b(framed inside an? elegant modern card layout with a clean outer margin border|with a clean outer margin border and \d+px empty margin buffers on all 4 sides|clean outer margin border|outer margin border|card layout with border|white border|decorative border|with outer border|framed inside a card)\b',
//   //         caseSensitive: false,
//   //       ),
//   //       'borderless full-bleed composition',
//   //     );
//   //
//   //
//   //     // ============================================================
//   //     // 3. UNIQUE CREATIVE VARIATION
//   //     // ============================================================
//   //
//   //     final creativeVariation =
//   //     buildCreativeVariationDirection();
//   //
//   //
//   //     // 3. Cleanse bottom/edge positioning phrases
//   //     prompt = prompt.replaceAll(
//   //       RegExp(
//   //         r'\b(at the (?:very )?bottom(?: edge| boundary| bar)?|in the (?:lower|bottom) (?:brand|contact|footer)(?: area| bar| strip)?|across the bottom(?: edge)?|along the bottom(?: edge)?|in the bottom third|bottom-center|at the bottom)\b',
//   //         caseSensitive: false,
//   //       ),
//   //       'in the upper-middle content area well above the bottom 25% safe zone',
//   //     );
//   //     prompt = prompt.replaceAll(
//   //       RegExp(
//   //         r'\b(at the very top edge|touching the top|flush with the top|at the top boundary)\b',
//   //         caseSensitive: false,
//   //       ),
//   //       'comfortably centered in the upper safe area',
//   //     );
//   //
//   //     final phone = contactNumber?.trim() ?? '';
//   //     final hasOffer = RegExp(
//   //       r'(\d+\s*%|\bdiscount\b|\boff\b|\boffer\b|\bbuy\s*\d+\s*get\b|\bdeal\b)',
//   //       caseSensitive: false,
//   //     ).hasMatch('$title $description');
//   //
//   //     // 4. Append safety net rules matching Laravel code
//   //     var safetyNet =
//   //         '''
//   //  MANDATORY BOTTOM 25% CLEARANCE (ZERO CROPPING): Keep the bottom 250 pixels (bottom 25% of the 1024x1024 square canvas, below Y = 770) completely clean and 100% free of ANY text, copy, CTA, buttons, business names, or badges. ALL text, headlines, bullets, and offer elements MUST stay in the upper 75% of the canvas. The bottom area is strictly reserved for post-processing address and watermark overlays.
//   //  MODERATE, BALANCED TYPOGRAPHY (NOT GIANT): Use refined, tasteful Canva Pro / Instagram editorial proportions. Do NOT make headlines, letters, or offer badges huge, massive, or screen-dominating. The headline should be medium-large and elegant. The discount badge should be a compact accent sticker (e.g. 150-180px in an upper corner or side, NOT a giant block blocking the center), leaving the hero photography unblocked.
//   //  STRICT NO-BULLET RULE: Do NOT add bullet points, service checklists, or feature pill badges unless the user explicitly provided points or a list in the description or title. For simple offers (e.g. "20% off on all"), keep copy strictly to a clean headline and a single subtitle or compact offer badge with zero bullet points or service lists.
//   //  COPY LANGUAGE (HIGHEST PRIORITY): $languageDirection Never switch languages because of the festival's culture or location.
//   //  SCRIPT AND TYPEFACE: Use a real, legible typeface with full glyph coverage and correct shaping for the chosen script. For Devanagari, use a Devanagari-capable face such as Noto Sans Devanagari or Noto Serif Devanagari; render matras, conjuncts, and headline marks correctly. For other scripts, use a font designed for that script and its reading direction. Never imitate a script with Latin-looking glyphs or pseudo-letters.
//   //  ABSOLUTE REQUIRED BRAND COPY: Render the exact business name "$businessName" once in the upper-center safe area, with identical spelling and spacing. This is mandatory and must be easy to read.
//   // ''';
//   //
//   //     if (phone.isNotEmpty) {
//   //       safetyNet +=
//   //           '''
//   //
//   //  ABSOLUTE PHONE NUMBER PRESERVATION — HIGHEST PRIORITY:
//   //
//   //  CUSTOMER-PROVIDED PHONE NUMBER: "$phone"
//   //
//   //  1. Copy the phone number EXACTLY as supplied by the customer.
//   //  2. Treat "$phone" as immutable, literal text, NOT as a number to interpret or regenerate.
//   //  3. Preserve every character exactly, including:
//   //     - All digits
//   //     - Leading zeros
//   //     - Country codes such as +91
//   //     - Plus (+) symbols
//   //     - Spaces
//   //     - Hyphens (-)
//   //     - Parentheses
//   //     - Any other supplied formatting.
//   //
//   //  4. NEVER add, remove, replace, rearrange, normalize, correct, complete, or modify any character.
//   //  5. NEVER convert the number into a different format.
//   //  6. NEVER assume the number must contain exactly 10 digits.
//   //  7. NEVER add an Indian country code (+91) unless it is already supplied.
//   //  8. NEVER generate a fake, alternative, or additional contact number.
//   //  9. Render the exact literal string "$phone" exactly ONCE.
//   //  10. Place it directly below or beside the business name in the upper-center safe area.
//   //
//   //  CRITICAL VALIDATION:
//   //  Before rendering, compare the contact text character-by-character against "$phone".
//   //  If even one character differs, the contact text is incorrect.
//   //  The original customer-provided string has absolute priority over visual design, typography, and formatting.
//   //
//   //  DO NOT AUTOCORRECT PHONE NUMBERS. DO NOT REFORMAT PHONE NUMBERS. COPY EXACTLY AS PROVIDED.
//   //  ''';
//   //     } else {
//   //       safetyNet += '''
//   //  NO CONTACT NUMBER PROVIDED:
//   //  Do not generate, invent, guess, or display any phone number.
//   //  ''';
//   //     }
//   //     safetyNet +=
//   //         '''
//   //  STRICT SINGLE DISCOUNT INSTANCE: Do NOT print the discount (e.g. 50% OFF) multiple times. Display it in ONLY ONE designated spot on the canvas (on the offer badge), never duplicated in both headline and badge.
//   //  TOP CORNERS CLEAR: Keep both top-left and top-right corners completely free of text, business name, and human faces so the circular logo emblem has clean negative space.
//   //  NO ADDRESS TEXT ON CANVAS: Do NOT render any street address, shop number, or location text on the canvas to avoid gibberish letters; the bottom 250px is strictly reserved for clean post-processing.
//   //  REQUIRED CONTENT ORDER: Exact business name and single contact number first in upper-center; campaign headline next; short smart offer keyphrases. Keep all required text separate, legible, high contrast, and safely in the upper 75% zone (above Y = 770). Preserve exact prices, discounts, quantities, dates, and offer conditions; do not invent currency, services, claims, or deadlines.
//   //  BUSINESS-CATEGORY FIT: Keep the greeting and copy credible for $categoryName. The business sends the greeting; do not imply it hosts or invites attendance at a religious event unless explicitly requested. Avoid generic filler such as 'Join us in honoring this sacred occasion.' For a greeting-only post, use a concise, warm wish from the business. If services or products are supplied, depict a realistic person, product, or environment that actually matches them; when a festival is named, make it feel festival-ready and visually connected to that festival without replacing the festival with generic stock imagery.
//   //  COMPOSITION VARIETY: Select a fresh layout suited to the current brief. Avoid clipping or crowding; keep all copy inside the upper 75% safe zone and at least 10% away from top/side edges.
//   //  SEASON & CAMPAIGN THEME ART DIRECTION: $seasonalDirection
//   //  SMART KEYWORD & BRIEF VISUALIZATION (REQUIRED): $keywordDirection
//   //  FESTIVAL ART DIRECTION (REQUIRED): $festivalDirection
//   //  PROMOTION ART DIRECTION (REQUIRED): $promotionDirection
//   //  SERVICE ART DIRECTION (REQUIRED): $serviceDirection
//   // ''';
//   //
//   //     if (!hasOffer) {
//   //       safetyNet += ' NO PROMOTIONAL VISUALS: This brief does not state a discount or commercial offer. Do not add sale badges, discount symbols, price tags, or urgency graphics.';
//   //     }
//   //
//   //     safetyNet += ' FINAL FESTIVAL CHECK: For a festival named in the title, explicitly visualize its own hallmark ritual or activity, participants, meaningful objects, and setting. A festival headline, festive palette, or generic celebration background alone is insufficient. Where the brief contains actual services or products, integrate one realistic, business-relevant hero subject in a secondary or balanced zone, styled for the same festival. Do not use a festival symbol as a substitute for its defining activity and never substitute another festival. For an unfamiliar event, use culturally neutral celebratory imagery rather than guessing another tradition. Never invent services, claims, prices, or deadlines.';
//   //
//   //     safetyNet += '''
//   //
//   // ==================================================
//   // STRICT ADDRESS BOUNDARY - HIGHEST PRIORITY
//   // ==================================================
//   //
//   // The business address is the FINAL content element
//   // at the bottom of the poster.
//   //
//   // - Keep ALL generated content above the address area.
//   // - Nothing must appear below the address.
//   // - No text, numbers, icons, images, decorations,
//   //   badges, buttons, shapes or visual elements below it.
//   // - Never place promotional content behind the address.
//   // - Never overlap the address with any other content.
//   // - Never place a footer, slogan, CTA or extra design
//   //   element after the address.
//   // - Keep the address completely visible and readable.
//   // - Maintain clear spacing above the address.
//   //
//   // The address must remain the LOWEST visible content
//   // on the entire poster.
//   //
//   // ABSOLUTE RULE:
//   // NOTHING BELOW THE ADDRESS.
//   // NOTHING OVERLAPPING THE ADDRESS.
//   // NOTHING AFTER THE ADDRESS.
//   //
//   // ''';
//   //
//   //     return prompt + safetyNet;
//   //   }
//
//   String buildBrandingDirection({
//     required String businessName,
//     required String? contactNumber,
//   }) {
//     return '''
// BUSINESS BRANDING:
// - Generate the exact business name "$businessName" inside the poster.
// - Generate the exact contact number "${contactNumber ?? ''}" inside the poster.
// - Keep the number directly below the business name.
// - Preserve every character and digit exactly.
// - Do not generate a logo. Flutter overlays the original logo separately.
// - Keep one visually calm corner area free for Flutter's logo patch.
// - Flutter selects the best available position; do not force top-left.
// ''';
//   }
//
//   String getContactActionLabel(String title, String description) {
//     final brief = '$title $description'.toLowerCase();
//
//     if (RegExp(r'\b(book|booking|appointment|reserve|reservation)\b')
//         .hasMatch(brief)) {
//       return 'Book an appointment';
//     }
//
//     if (RegExp(r'\b(order|delivery|buy|purchase)\b').hasMatch(brief)) {
//       return 'Order now';
//     }
//
//     if (RegExp(r'\b(enquir|inquir|know more|more information)\b')
//         .hasMatch(brief)) {
//       return 'For enquiries';
//     }
//
//     return 'Call';
//   }
//
//   String getCopyLanguageDirection(String title, String description) {
//     final source = '$title $description';
//
//     // Check Devanagari characters (Marathi / Hindi).
//     final hasDevanagari = source.runes.any(
//       (rune) => rune >= 0x0900 && rune <= 0x097F,
//     );
//
//     if (hasDevanagari) {
//       return '''
// The supplied text uses Devanagari script.
// Keep all campaign copy in the same source language and script.
// Distinguish Marathi from Hindi using the supplied wording.
// Do not default to Hindi because of the festival.
// Do not transliterate or translate the copy.
// ''';
//     }
//
//     // Check English / Latin characters.
//     final hasLatin = source.runes.any(
//       (rune) =>
//           (rune >= 0x0041 && rune <= 0x005A) ||
//           (rune >= 0x0061 && rune <= 0x007A),
//     );
//
//     if (hasLatin) {
//       return '''
// The supplied text uses Latin script.
// Keep the campaign copy in the language actually used by the supplied fields.
// A festival name does not mean that the language should change.
// Do not translate or transliterate the copy.
// ''';
//     }
//
//     return '''
// Detect the language from the supplied title and description.
// Keep all copy in the same language and script.
// Do not infer language from the festival or business category.
// ''';
//   }
//
//   //   String getCopyLanguageDirection(String title, String description) {
//   //     final source = '$title $description';
//   //
//   //     if (RegExp(r'\p{Devanagari}', unicode: true).hasMatch(source)) {
//   //       return '''
//   // The supplied text uses Devanagari.
//   // Keep all campaign copy in the same source language and script.
//   // Distinguish Marathi from Hindi using the supplied wording.
//   // Do not default to Hindi because of the festival.
//   // Do not transliterate or translate the copy.
//   // ''';
//   //     }
//   //
//   //     if (RegExp(r'\p{Latin}', unicode: true).hasMatch(source)) {
//   //       return '''
//   // The supplied text uses Latin script.
//   // Keep the campaign copy in the language actually used by the supplied fields.
//   // A festival name does not mean that the language should change.
//   // Do not translate or transliterate the copy.
//   // ''';
//   //     }
//   //
//   //     return '''
//   // Detect the language from the supplied title and description.
//   // Keep all copy in the same language and script.
//   // Do not infer language from the festival or business category.
//   // ''';
//   //   }
//
//   String getFestivalArtDirection(String title, String description) {
//     final brief = '$title $description'.toLowerCase();
//
//     // Specific festival rules must appear before general festival rules.
//     final scenes = <MapEntry<RegExp, String>>[
//       MapEntry(
//         RegExp(r'guru\s*nanak|gurpurab'),
//         'GURU NANAK JAYANTI: Show an illuminated Golden Temple or gurdwara, '
//         'Nishan Sahib, devotees, and langar seva. Use warm saffron and gold '
//         'lighting with deep evening blue.',
//       ),
//       MapEntry(
//         RegExp(r'gudi\s*padwa'),
//         'GUDI PADWA: Show an authentic Maharashtrian Gudi with bright silk '
//         'cloth, inverted brass kalash, neem and mango leaves, sugar garland, '
//         'rangoli, and festive home sweets.',
//       ),
//       MapEntry(
//         RegExp(r'vasu\s*baras|vasubaras|govatsa'),
//         'VASUBARAS: Show a decorated cow and calf as the central scene. '
//         'A family respectfully offers flowers, tilak, and aarti.',
//       ),
//       MapEntry(
//         RegExp(r'dhanteras|dhantrayodashi'),
//         'DHANTERAS: Show brass kalash, new gold or silver jewellery or '
//         'utensils, clay diyas, marigolds, and rangoli.',
//       ),
//       MapEntry(
//         RegExp(r'naraka\s*chaturdashi|chhoti\s*diwali|kali\s*chaudas'),
//         'NARAKA CHATURDASHI: Show an authentic pre-Diwali abhyanga snan '
//         'preparation, clay diyas, rangoli, and a decorated Indian home.',
//       ),
//       MapEntry(
//         RegExp(r'lakshmi\s*puja|laxmi\s*pujan|chopda\s*pujan'),
//         'LAKSHMI PUJA: Show a respectful home puja with Lakshmi altar, '
//         'lotus, marigolds, diyas, rangoli, and fresh account books.',
//       ),
//       MapEntry(
//         RegExp(r'govardhan\s*puja|annakut'),
//         'GOVARDHAN PUJA: Show a vegetarian annakut food offering, '
//         'cow-worship details, flowers, diyas, and devotees.',
//       ),
//       MapEntry(
//         RegExp(r'bhai\s*dooj|bhau\s*beej|bhai\s*duj'),
//         'BHAU BEEJ: Show a sister applying tilak to her brother, with '
//         'a decorated puja thali, diya, rice, and sweets.',
//       ),
//       MapEntry(
//         RegExp(r'diwali|deepavali'),
//         'DIWALI: Show families lighting clay diyas around colourful '
//         'rangoli, marigold garlands, warm home lighting, and subtle fireworks.',
//       ),
//       MapEntry(
//         RegExp(r'lohri'),
//         'LOHRI: Show a Punjabi winter bonfire celebration, families '
//         'offering rewri and peanuts, dhol drummers, and festive attire.',
//       ),
//       MapEntry(
//         RegExp(r'pongal'),
//         'PONGAL: Show a decorated earthen pot boiling over with sweet '
//         'milk-rice pongal, sugarcane, turmeric, and traditional kolam.',
//       ),
//       MapEntry(
//         RegExp(r'makar\s*sankranti|uttarayan'),
//         'MAKAR SANKRANTI: Show colourful kites in a sunny sky, rooftop '
//         'celebrations, kite reels, and tilgul sweets.',
//       ),
//       MapEntry(
//         RegExp(r'holi|dhulivandan|rangpanchami|holika\s*dahan'),
//         'HOLI: Show joyful people playing with vivid organic gulal '
//         'powder, cheerful faces, and a bright spring atmosphere.',
//       ),
//       MapEntry(
//         RegExp(r'ugadi|yugadi'),
//         'UGADI: Show Ugadi Pachadi, mango leaf toran, traditional attire, '
//         'and an authentic Telugu or Kannada New Year setting.',
//       ),
//       MapEntry(
//         RegExp(r'vishu'),
//         'VISHU: Show a traditional Vishukkani with brass uruli, '
//         'yellow Kanikkonna flowers, fruits, mirror, and oil lamp.',
//       ),
//       MapEntry(
//         RegExp(r'akshaya\s*tritiya'),
//         'AKSHAYA TRITIYA: Show gold jewellery, brass kalash, flowers, '
//         'and auspicious family celebrations.',
//       ),
//       MapEntry(
//         RegExp(r'raksha\s*bandhan|rakhi'),
//         'RAKSHA BANDHAN: Show a sister tying a rakhi on her brother’s '
//         'wrist with a decorated puja thali and sweets.',
//       ),
//       MapEntry(
//         RegExp(r'janmashtami|gokulashtami|dahi\s*handi'),
//         'JANMASHTAMI: Show an energetic Dahi Handi human pyramid, '
//         'earthen butter pot, peacock feathers, and festive decorations.',
//       ),
//       MapEntry(
//         RegExp(r'ganesh\s*chaturthi|ganpati|ganesh\s*utsav'),
//         'GANESH CHATURTHI: Show a decorated Ganesha idol, hibiscus, '
//         'modaks, durva grass, diyas, and aarti.',
//       ),
//       MapEntry(
//         RegExp(r'onam|thiruvonam'),
//         'ONAM: Show an intricate Pookalam, Kerala Kasavu attire, '
//         'and a traditional Onam Sadya served on banana leaves.',
//       ),
//       MapEntry(
//         RegExp(r'navratri|navratra'),
//         'NAVRATRI: Show a culturally appropriate garba or dandiya '
//         'celebration with traditional attire and festive lighting.',
//       ),
//       MapEntry(
//         RegExp(r'christmas'),
//         'CHRISTMAS: Show a decorated Christmas tree, warm lights, '
//         'gifts, and a joyful family celebration.',
//       ),
//       MapEntry(
//         RegExp(r'eid|ramzan|ramadan'),
//         'EID: Show a tasteful Eid celebration with a crescent motif, '
//         'lanterns, traditional attire, and family gathering.',
//       ),
//       MapEntry(
//         RegExp(r'independence\s*day|15\s*august'),
//         'INDEPENDENCE DAY: Show the Indian tricolour, a respectful '
//         'national celebration, and patriotic visual elements.',
//       ),
//       MapEntry(
//         RegExp(r'republic\s*day|26\s*january'),
//         'REPUBLIC DAY: Show the Indian tricolour and a respectful '
//         'patriotic celebration.',
//       ),
//     ];
//
//     for (final scene in scenes) {
//       if (scene.key.hasMatch(brief)) {
//         return scene.value;
//       }
//     }
//
//     return 'No specific festival detected. Use a visual theme based on '
//         'the actual campaign title and description. Do not guess a festival.';
//   }
//
//   String getSeasonalAndThemeArtDirection(String title, String description) {
//     final brief = '$title $description'.toLowerCase();
//
//     final themes = <MapEntry<RegExp, String>>[
//       MapEntry(
//         RegExp(r'\bsummer\b'),
//         'SUMMER: bright natural sunlight, fresh colours, light clothing, '
//         'and an airy atmosphere.',
//       ),
//       MapEntry(
//         RegExp(r'\bwinter\b'),
//         'WINTER: cool atmosphere, warm clothing, soft golden lighting, '
//         'and a cosy environment.',
//       ),
//       MapEntry(
//         RegExp(r'\bmonsoon|rainy season\b'),
//         'MONSOON: realistic rainfall, fresh greenery, reflections, '
//         'and a refreshing atmosphere.',
//       ),
//       MapEntry(
//         RegExp(r'\bspring\b'),
//         'SPRING: fresh flowers, natural greens, soft daylight, '
//         'and a lively atmosphere.',
//       ),
//       MapEntry(
//         RegExp(r'\bgrand opening|inauguration\b'),
//         'GRAND OPENING: elegant entrance, tasteful celebration, '
//         'fresh floral decoration, and premium launch styling.',
//       ),
//       MapEntry(
//         RegExp(r'\banniversary\b'),
//         'ANNIVERSARY: sophisticated celebration details, subtle '
//         'decorative accents, and a premium celebratory atmosphere.',
//       ),
//       MapEntry(
//         RegExp(r'\bwedding season|wedding\b'),
//         'WEDDING: refined floral styling, elegant fabrics, warm '
//         'lighting, and a celebratory wedding atmosphere.',
//       ),
//       MapEntry(
//         RegExp(r'\bback to school\b'),
//         'BACK TO SCHOOL: books, notebooks, stationery, and a bright '
//         'educational environment.',
//       ),
//       MapEntry(
//         RegExp(r'\bfitness\b'),
//         'FITNESS: energetic but realistic movement, activewear, '
//         'and a modern fitness environment.',
//       ),
//       MapEntry(
//         RegExp(r'\btravel getaway|vacation\b'),
//         'TRAVEL: authentic destination scenery, travellers, '
//         'luggage, and natural daylight.',
//       ),
//     ];
//
//     for (final theme in themes) {
//       if (theme.key.hasMatch(brief)) return theme.value;
//     }
//
//     return 'No specific season or campaign theme detected. '
//         'Choose an aesthetic based on the supplied business and campaign.';
//   }
//
//   String extractBriefKeywordDirection(String title, String description) {
//     final brief = '$title $description'.toLowerCase();
//
//     final keywords = <MapEntry<RegExp, String>>[
//       MapEntry(
//         RegExp(r'\bshirt|t-shirt|jeans|trouser|clothing|apparel\b'),
//         'APPAREL: show the actual garments with realistic fabric, '
//         'fit, texture, and a premium fashion presentation.',
//       ),
//       MapEntry(
//         RegExp(r'\bfood|restaurant|hotel|cafe|menu|dish\b'),
//         'FOOD: show appetising, realistic food or the actual dining '
//         'experience. Avoid unrelated products.',
//       ),
//       MapEntry(
//         RegExp(r'\bmobile|smartphone|phone|laptop|computer\b'),
//         'ELECTRONICS: show the actual electronic product with '
//         'realistic proportions and premium product lighting.',
//       ),
//       MapEntry(
//         RegExp(r'\bcar|bike|vehicle|automobile\b'),
//         'AUTOMOTIVE: show the relevant vehicle in a realistic '
//         'setting with accurate proportions.',
//       ),
//       MapEntry(
//         RegExp(r'\bsalon|haircut|beauty|spa|makeup\b'),
//         'BEAUTY: show a realistic salon or beauty service '
//         'with professional tools and a clean environment.',
//       ),
//       MapEntry(
//         RegExp(r'\bdoctor|clinic|hospital|dental\b'),
//         'HEALTHCARE: show a clean, professional clinical '
//         'environment and appropriate healthcare personnel.',
//       ),
//       MapEntry(
//         RegExp(r'\bcoaching|tuition|school|college|education\b'),
//         'EDUCATION: show a teacher, students, learning materials, '
//         'or a realistic classroom.',
//       ),
//       MapEntry(
//         RegExp(r'\btravel|tour|holiday|hotel|resort\b'),
//         'TRAVEL: show real travellers or guests in a relevant '
//         'destination or hospitality setting.',
//       ),
//       MapEntry(
//         RegExp(r'\bjewellery|jewelry|gold|diamond\b'),
//         'JEWELLERY: show the actual jewellery with accurate '
//         'craftsmanship and premium display lighting.',
//       ),
//     ];
//
//     for (final item in keywords) {
//       if (item.key.hasMatch(brief)) return item.value;
//     }
//
//     return 'Show one realistic hero subject genuinely related to '
//         'the supplied title and description. Avoid generic stock imagery.';
//   }
//
//   String getPromotionArtDirection(String title, String description) {
//     final brief = '$title $description';
//
//     final hasOffer = RegExp(
//       r'(\d+\s*%|\bdiscount\b|\boff\b|\boffer\b|'
//       r'\bbuy\s*\d+\s*get\b|\bdeal\b|\bsale\b)',
//       caseSensitive: false,
//     ).hasMatch(brief);
//
//     if (!hasOffer) {
//       return 'NO OFFER: Do not add discount badges, sale labels, '
//           'price tags, or urgency graphics.';
//     }
//
//     return 'PROMOTION: Preserve the exact supplied discount, price, '
//         'quantity, and conditions. Use only one compact offer badge. '
//         'Do not invent a discount or currency symbol.';
//   }
//
//   String getServiceArtDirection({
//     required String categoryName,
//     required String businessAbout,
//     required String title,
//     required String description,
//   }) {
//     final brief = '$categoryName $businessAbout $title $description'
//         .toLowerCase();
//
//     final directions = <MapEntry<RegExp, String>>[
//       MapEntry(
//         RegExp(r'\b(salon|hair|beauty|spa|makeup)\b'),
//         'SALON SERVICE: show a professional stylist performing a '
//         'realistic salon service in a clean modern salon.',
//       ),
//       MapEntry(
//         RegExp(r'\b(restaurant|cafe|food|bakery|cake)\b'),
//         'FOOD SERVICE: show the actual food or a realistic chef '
//         'preparing food in a clean professional kitchen.',
//       ),
//       MapEntry(
//         RegExp(r'\b(doctor|clinic|hospital|dental|medical)\b'),
//         'HEALTHCARE: show a qualified healthcare professional in '
//         'a clean clinic. Avoid unsupported medical claims.',
//       ),
//       MapEntry(
//         RegExp(r'\b(travel|tour|tourism|holiday|hotel|resort)\b'),
//         'TRAVEL: show real travellers enjoying a relevant destination '
//         'or hospitality experience.',
//       ),
//       MapEntry(
//         RegExp(r'\b(fashion|boutique|saree|clothing|garment)\b'),
//         'FASHION: show relevant garments on models or elegant '
//         'mannequins in a premium boutique.',
//       ),
//       MapEntry(
//         RegExp(r'\b(jewellery|jewelry|gold|silver|diamond)\b'),
//         'JEWELLERY: show finely crafted jewellery in a premium '
//         'boutique display.',
//       ),
//       MapEntry(
//         RegExp(r'\b(coaching|tuition|academy|school|college)\b'),
//         'EDUCATION: show a teacher and students in a modern '
//         'classroom with relevant learning materials.',
//       ),
//       MapEntry(
//         RegExp(r'\b(gym|fitness|workout|yoga)\b'),
//         'FITNESS: show a realistic exercise or yoga activity '
//         'in a clean professional fitness environment.',
//       ),
//       MapEntry(
//         RegExp(r'\b(real estate|property|builder|apartment|villa)\b'),
//         'REAL ESTATE: show a realistic contemporary property '
//         'with attractive architectural lighting.',
//       ),
//       MapEntry(
//         RegExp(r'\b(furniture|sofa|carpenter|interior)\b'),
//         'INTERIORS: show relevant furniture or a professionally '
//         'designed living space.',
//       ),
//       MapEntry(
//         RegExp(r'\b(computer|laptop|mobile|electronics|repair)\b'),
//         'TECHNICAL SERVICE: show a technician working with '
//         'appropriate equipment in a professional workspace.',
//       ),
//     ];
//
//     for (final direction in directions) {
//       if (direction.key.hasMatch(brief)) return direction.value;
//     }
//
//     return 'BUSINESS SERVICE FIT: show a realistic person, product, '
//         'or environment genuinely relevant to the $categoryName business. '
//         'Use the supplied description to choose the subject.';
//   }
// }
// - Use full respectful honorifics for revered people, such as "Dr. Babasaheb Ambedkar", "Chhatrapati Shivaji Maharaj", and "Guru Nanak Dev Ji".
