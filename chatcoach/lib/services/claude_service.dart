import 'dart:convert';
import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'credit_manager.dart';
import 'user_profile_manager.dart';

class ClaudeService {
  static const String _apiUrl  = 'https://api.anthropic.com/v1/messages';
  static final String _apiKey = dotenv.env['CLAUDE_API_KEY'] ?? '';
  static const String _model   = 'claude-haiku-4-5-20251001';
  static const String _vision  = 'claude-sonnet-4-6';

  static const Map<String, int> _maxTokens = {
    'starter':          1200,
    'reply':             500,
    'rescue':            550,
    'mind_reader':       700,
    'health':            650,
    'profile':           800,
    'strategy':          900,
    'profile_analyzer':  800,
    'reality_check':     400,
    'behavior_analysis': 700,
  };

  static const String _systemBase = '''
You are a concise dating coach AI. Give practical, psychologically smart advice.
Keep responses tight. No filler. No repetition.
CRITICAL: Return ONLY valid JSON. No markdown. No extra text. Just the JSON object.
''';

  /// Injects user profile as a short context line (~20 tokens) into every prompt.
  /// Zero extra API cost — it's part of the existing user message.
  static String get _userCtx {
    final p = UserProfileManager.profile;
    if (p == null) return '';
    return '\n[User context: ${p.aiContext}]\n';
  }

  // ─── Screenshot reader ────────────────────────────────────────────────────

  static Future<String> extractTextFromImages(List<File> imageFiles) async {
    final contentList = <Map<String, dynamic>>[];
    for (final file in imageFiles) {
      final bytes = await file.readAsBytes();
      final base64Image = base64Encode(bytes);
      final ext = file.path.split('.').last.toLowerCase();
      final mediaType = ext == 'png' ? 'image/png' : 'image/jpeg';
      contentList.add({
        'type': 'image',
        'source': {'type': 'base64', 'media_type': mediaType, 'data': base64Image},
      });
    }
    contentList.add({
      'type': 'text',
      'text': 'Extract all visible text from the screenshot(s). Output only the raw text. Nothing else.',
    });
    final response = await http.post(
      Uri.parse(_apiUrl),
      headers: {
        'Content-Type': 'application/json',
        'x-api-key': _apiKey,
        'anthropic-version': '2023-06-01',
      },
      body: jsonEncode({
        'model': _vision,
        'max_tokens': 1500,
        'messages': [{'role': 'user', 'content': contentList}],
      }),
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['content'][0]['text'] as String;
    }
    final err = jsonDecode(response.body);
    throw ApiException('Screenshot read failed: ${err['error']?['message'] ?? 'Unknown'}');
  }

  // ─── Extract profile info from screenshot (for Add Target auto-fill) ────────

  /// Uses vision model to read a dating/social profile screenshot and extract
  /// structured data: name, platform, personality, interests, about.
  /// Zero credits used — called only once during target creation.
  static Future<Map<String, dynamic>> extractProfileFromImage(File imageFile) async {
    final bytes = await imageFile.readAsBytes();
    final base64Image = base64Encode(bytes);
    final ext = imageFile.path.split('.').last.toLowerCase();
    final mediaType = ext == 'png' ? 'image/png' : 'image/jpeg';

    final response = await http.post(
      Uri.parse(_apiUrl),
      headers: {
        'Content-Type': 'application/json',
        'x-api-key': _apiKey,
        'anthropic-version': '2023-06-01',
      },
      body: jsonEncode({
        'model': _vision,
        'max_tokens': 600,
        'messages': [
          {
            'role': 'user',
            'content': [
              {'type': 'image', 'source': {'type': 'base64', 'media_type': mediaType, 'data': base64Image}},
              {
                'type': 'text',
                'text': '''Analyze this profile screenshot. Extract info and return ONLY a JSON object, nothing else:
{
  "name": "their first name if visible, else empty string",
  "platform": "Instagram|Bumble|Tinder|Hinge|Snapchat|WhatsApp|LinkedIn|unknown — detect from UI",
  "about": "their bio, caption, or description text, max 150 words",
  "personality": "1-2 sentence personality read based on their profile, tone, emojis, photos described",
  "interests": "comma-separated list of interests/hobbies visible in profile"
}
If a field is not visible, use empty string. No markdown. Just the JSON.'''
              }
            ]
          }
        ],
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final text = (data['content'][0]['text'] as String).trim();
      return _parseJson(text);
    }
    final err = jsonDecode(response.body);
    throw ApiException('Profile read failed: ${err['error']?['message'] ?? 'Unknown'}');
  }

  // ─── Core caller ──────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> _callApi(String prompt, String featureKey) async {
    final creditError = CreditManager.canUseFeature(featureKey);
    if (creditError != null) throw CreditException(creditError);

    final maxOut = _maxTokens[featureKey] ?? 600;
    try {
      final response = await http.post(
        Uri.parse(_apiUrl),
        headers: {
          'Content-Type': 'application/json',
          'x-api-key': _apiKey,
          'anthropic-version': '2023-06-01',
        },
        body: jsonEncode({
          'model': _model,
          'max_tokens': maxOut,
          'system': _systemBase,
          'messages': [{'role': 'user', 'content': prompt}],
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final text = (data['content'][0]['text'] as String).trim();
        await CreditManager.deductCredits(featureKey);
        return _parseJson(text);
      } else if (response.statusCode == 429) {
        throw const ApiException('Rate limit hit. Try again in a moment.');
      } else {
        throw ApiException('API error ${response.statusCode}');
      }
    } on CreditException { rethrow; }
    catch (e) { throw ApiException('Connection failed: $e'); }
  }

  static Map<String, dynamic> _parseJson(String text) {
    var clean = text.replaceAll(RegExp(r'```json|```'), '').trim();
    final start = clean.indexOf('{');
    final end   = clean.lastIndexOf('}');
    if (start == -1 || end == -1) {
      throw const ApiException('Response was cut off. Try again.');
    }
    clean = clean.substring(start, end + 1);
    try {
      return jsonDecode(clean);
    } catch (_) {
      throw const ApiException('Response was cut off. Try again.');
    }
  }

  // ─── FEATURE: Conversation Opener ────────────────────────────────────────

  static Future<Map<String, dynamic>> generateOpeners({
    required String name,
    required String about,
    required String platform,
    required String yourGoal,
  }) async {
    final prompt = '''
Generate opening messages tailored to the user's personality and style.
$_userCtx
Person: ${name.isEmpty ? 'unknown' : name} | Platform: $platform | Goal: $yourGoal
About them: ${_truncate(about, 400)}

Style: use their OWN profile words/goals/facts back at them cleverly.
RULES:
- Mine their profile for specific words, goals, habits, quirks
- Flip their words back at them playfully
- End with a question they CANNOT ignore
- Never generic. No compliments on looks. No "hey". No pickup lines
- Write in the user's natural communication style (from their context)

Return JSON:
{"openers":[{"message":"full opener text","profile_detail_used":"exact thing used","tone":"Witty|Teasing|Charming|Playful|Bold","smile_trigger":"why this works","reply_hook":"why they must respond"}],"golden_rule":"one key advice","avoid":"what NOT to do","their_likely_type":"brief personality read"}
5 openers. Each under 35 words.''';
    return await _callApi(prompt, 'starter');
  }

  // ─── FEATURE: Reply Suggestions ──────────────────────────────────────────

  static Future<Map<String, dynamic>> suggestReplies({
    required String chatHistory,
    required String theirLastMessage,
    required String yourSituation,
  }) async {
    final prompt = '''
Suggest replies that match the user's natural style.
$_userCtx
Their last message: "${_truncate(theirLastMessage, 200)}"
Context: $yourSituation
Recent chat:\n${CreditManager.sanitizeInput(chatHistory)}

Return JSON:
{"replies":[{"text":"reply","label":"Safe|Bold|Playful|Vulnerable|Witty","why":"1 sentence","risk_level":"Low|Medium|High","expected_reaction":"brief"}],"timing":{"advice":"when","wait_minutes":0,"reason":"brief"},"avoid":"what not to say","their_vibe":"1 sentence","power_move":"bold option"}
3 replies. Each under 20 words. Write in the user's style.''';
    return await _callApi(prompt, 'reply');
  }

  // ─── FEATURE: Mind Reader ─────────────────────────────────────────────────

  static Future<Map<String, dynamic>> analyzeMindset({
    required String chatHistory,
    required String theirBehavior,
  }) async {
    final prompt = '''
Analyze mindset and interest level. Consider the user's known weaknesses when identifying mistakes.
$_userCtx
Chat:\n${CreditManager.sanitizeInput(chatHistory)}
Other signals: ${_truncate(theirBehavior, 200)}

Return JSON:
{"interest_score":0-100,"interest_label":"Very Interested|Interested|Neutral|Losing Interest|Not Interested","what_they_think":"2 sentences","their_personality":"1 sentence","signals":{"positive":["max 3"],"negative":["max 3"],"neutral":["max 2"]},"their_attachment_style":"Secure|Anxious|Avoidant|Fearful","attachment_explanation":"1 sentence","what_they_want":"1 sentence","your_mistakes":["max 3 — specific to this user's weaknesses"],"what_to_do_next":"1-2 sentences","red_flags":["max 2"],"green_flags":["max 2"]}''';
    return await _callApi(prompt, 'mind_reader');
  }

  // ─── FEATURE: Rescue Chat ─────────────────────────────────────────────────

  static Future<Map<String, dynamic>> rescueChat({
    required String chatHistory,
    required String whatHappened,
  }) async {
    final prompt = '''
Rescue this dying conversation. Write rescue messages in the user's natural style.
$_userCtx
Chat:\n${CreditManager.sanitizeInput(chatHistory)}
What happened: ${_truncate(whatHappened, 200)}

Return JSON:
{"diagnosis":"1 sentence","rescue_moves":[{"message":"under 20 words","type":"Topic shift|Callback|Playful tease|Vulnerability|Bold question","explanation":"1 sentence","energy_shift":"brief"}],"should_you_text":true,"if_no_text_reason":"if false","the_real_problem":"1 sentence","nuclear_option":"1 bold message","lesson":"1 sentence"}
4 rescue moves max.''';
    return await _callApi(prompt, 'rescue');
  }

  // ─── FEATURE: Health Score ────────────────────────────────────────────────

  static Future<Map<String, dynamic>> scoreHealth({required String chatHistory}) async {
    final prompt = '''
Score this conversation health. Be extra strict about the user's known weaknesses.
$_userCtx
Chat:\n${CreditManager.sanitizeInput(chatHistory)}

Return JSON:
{"overall_score":0-100,"grade":"A|B|C|D|F","scores":{"balance":0-100,"attraction":0-100,"depth":0-100,"your_value":0-100,"their_engagement":0-100},"you_are":["3 words"],"you_seem":"1 sentence","biggest_mistake":"1 sentence","biggest_strength":"1 sentence","quick_fixes":[{"fix":"tip","impact":"High|Medium|Low"}],"vibe_check":"2 sentences"}
3 quick fixes max.''';
    return await _callApi(prompt, 'health');
  }

  // ─── FEATURE: Profile Builder ─────────────────────────────────────────────

  static Future<Map<String, dynamic>> buildProfile({
    required String name,
    required String age,
    required String gender,
    required String interests,
    required String job,
    required String vibe,
    required String platform,
    required String currentBio,
  }) async {
    final prompt = '''
Build profile bio.
$_userCtx
Platform: $platform | Gender: $gender | Name: $name | Age: $age | Job: ${job.isEmpty ? '-' : job}
Interests: ${_truncate(interests, 300)}
Vibe: ${_truncate(vibe, 100)}
Current bio: ${_truncate(currentBio, 400)}

Return JSON:
{"your_brand":"1 sentence","bios":[{"text":"under 60 words","style":"Witty|Confident|Mysterious|Warm|Bold|Playful","why":"1 sentence"}],"headlines":[{"text":"under 10 words","tone":"Professional|Casual|Funny","why":"brief"}],"prompt_answers":[{"question":"app prompt","answer":"under 15 words"}],"bio_red_flags":["max 3"],"photo_tips":["3 tips"]}
3 bios, 2 headlines, 3 prompts. ${platform == 'LinkedIn' ? 'Professional tone.' : ''}''';
    return await _callApi(prompt, 'profile');
  }

  // ─── FEATURE: Strategy Engine ─────────────────────────────────────────────

  static Future<Map<String, dynamic>> getStrategy({
    required String targetName,
    required String platform,
    required String personality,
    required String firstImpression,
    required String goal,
    required int latestInterestScore,
    required int historyCount,
  }) async {
    final prompt = '''
Create a personalized connection roadmap. Account for the user's communication style and weaknesses.
$_userCtx
Target: $targetName | Platform: $platform | Goal: $goal
Personality: ${personality.isEmpty ? 'unknown' : personality}
First impression: ${firstImpression.isEmpty ? 'unknown' : firstImpression}
Current interest score: $latestInterestScore/100 (${historyCount == 0 ? 'not yet tracked' : 'tracked $historyCount times'})

Stage guide:
0-20: Complete stranger / cold
21-40: Aware / early interest
41-60: Warming up / building rapport
61-80: Genuinely interested / building attraction
81-100: Highly invested / ready to meet

Return JSON:
{
  "current_stage": "stage name",
  "stage_description": "1 sentence",
  "next_moves": [{"priority":1,"action":"action name","message":"example under 20 words","why":"psychological reason","timing":"Today|This week|After 2 days"}],
  "what_not_to_do": ["max 3 — specific to user's weaknesses"],
  "goal_this_week": "single clear sentence",
  "timeline": "realistic timeline to next milestone"
}
Give 3-4 next_moves. Be specific. No generic dating advice.''';
    return await _callApi(prompt, 'strategy');
  }

  // ─── FEATURE: Profile Analyzer ────────────────────────────────────────────

  static Future<Map<String, dynamic>> analyzeProfile({
    required String bio,
    required String name,
    required String platform,
  }) async {
    final prompt = '''
Analyze this person's profile/behavior and give a detailed personality read.
$_userCtx
Name: ${name.isEmpty ? 'unknown' : name} | Platform: $platform
Their bio / behavior / posts:
${_truncate(bio, 600)}

Return JSON:
{
  "personality_type": "creative label e.g. 'The Ambitious Dreamer'",
  "mbti_hint": "most likely MBTI e.g. ENFP",
  "green_flags": ["max 4 — from their profile"],
  "red_flags": ["max 3 — warning signs"],
  "what_she_wants": "1 sentence",
  "approach_style": "1-2 sentences — HOW to talk to this person specifically",
  "topics_she_loves": ["3-5 topics"],
  "avoid": "1 sentence",
  "opening_angle": "1-2 sentences on best hook based on her profile"
}
Base on what's actually in the input. No generic advice.''';
    return await _callApi(prompt, 'profile_analyzer');
  }

  // ─── FEATURE: Reality Check ───────────────────────────────────────────────

  static Future<Map<String, dynamic>> realityCheck({
    required String chatHistory,
    required String targetName,
    required int interestScore,
  }) async {
    final prompt = '''
Give an honest reality check on this connection.
$_userCtx
Person: $targetName | Interest score: $interestScore/100
Chat:\n${_truncate(chatHistory, 500)}

Return JSON:
{"verdict":"Worth pursuing|Proceed with caution|Move on","verdict_reason":"2 sentences","her_real_interest_level":"High|Medium|Low|Very Low","red_flags":["max 3"],"your_mistakes":["max 2"],"what_would_change_things":"what needs to happen","the_hard_truth":"1 powerful sentence"}''';
    return await _callApi(prompt, 'reality_check');
  }

  // ─── FEATURE: Behavior Analysis (Home screen deep insight) ───────────────

  /// Analyzes the user's OWN patterns across all conversations.
  /// Called from Home screen — 1 API call, triggered manually.
  static Future<Map<String, dynamic>> analyzeMyBehavior({
    required String context,
    required dynamic profile,
  }) async {
    final profileStr = profile != null
        ? 'User: ${profile.name}. Vibe: ${profile.vibe}. Weaknesses: ${profile.weaknesses.join(", ")}. Goal: ${profile.goal}.'
        : 'No profile set.';

    final prompt = '''
Analyze this person's dating behavior patterns and give a self-improvement report.

$profileStr
Conversation data: $context

Be honest, specific, and constructive. Reference their known weaknesses.
Return JSON:
{
  "summary": "2 sentences of honest overall assessment",
  "strengths": ["max 3 — what they're doing well across all conversations"],
  "negative_patterns": ["max 3 — specific recurring problems from the data"],
  "root_cause": "1 sentence — the deeper reason behind their struggles",
  "action_plan": ["3 specific numbered steps to improve, ordered by impact"],
  "mindset_shift": "1 powerful reframe for how they should think about dating"
}''';
    return await _callApi(prompt, 'behavior_analysis');
  }

  // ─── Utility ──────────────────────────────────────────────────────────────

  static String _truncate(String text, int maxChars) {
    if (text.length <= maxChars) return text;
    return '${text.substring(0, maxChars)}...';
  }
}

class CreditException implements Exception {
  final String message;
  const CreditException(this.message);
  @override String toString() => message;
}

class ApiException implements Exception {
  final String message;
  const ApiException(this.message);
  @override String toString() => message;
}
