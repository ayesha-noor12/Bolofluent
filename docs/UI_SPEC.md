# Bolo Fluent — UI Spec (v2, Dec 2026)

Single source of truth for the Flutter app's look, components, flow and folder structure.
It replaces the colour, typography and component parts of DESIGN_SYSTEM.md.
The mascot's moods and behaviour from DESIGN_SYSTEM.md §9 still apply (recoloured here).

---

## 1. Principles
- ONE hue: deep purple. Calm, modern, refined. Not bubbly, not multicolour.
- No rainbow tiles, badges or streak colours. Everything is a shade of the purple family.
  Only functional colours outside it: muted red (errors), amber (warnings), green (correct/success).
- Dark screens: splash, onboarding, welcome, all auth screens, placement intro/result,
  quiz/level result, celebrations, peer-match searching.
- Light screens: everything inside the app (tabs, lessons, practice, progress, profile).
- One main action per screen. Generous white space. Motion only when it means something.
- Every screen must work at 360 dp width and with system text size 130 %.
- The app must feel finished: no server/debug messages, no bare placeholder screens.
  Modules without a backend yet use realistic demo data and complete UI.

## 2. Design tokens — `lib/core/theme/`
Screens and widgets never hard-code colours, font sizes, spacing, radius or durations.

### 2.1 Colours — `app_colors.dart` (`AppColors`)
| Token | Hex | Use |
|---|---|---|
| midnight | #140B26 | Darkest: dark-screen background (bottom of gradient) |
| plum | #221440 | Panels on dark screens |
| primary | #3A1F78 | Main buttons and highlight cards on light screens |
| primaryPressed | #2C175E | Pressed primary |
| violet | #6A4BC4 | Links, focus rings, progress fill, mascot body, icons |
| lilac | #CDBFF2 | The one accent: main button on dark screens, active nav tab |
| lilacSoft | #EDE7FB | Chips, icon squares, selected rows, progress track |
| mist | #F5F2FB | Input fill, skeletons |
| background | #FAF8FD | Light-screen background |
| surface | #FFFFFF | Cards, sheets |
| ink | #1A1030 | Main text on light |
| inkMuted | #6F6688 | Secondary text on light |
| divider | #E6E0F2 | Hairlines, card borders |
| onDark | #FFFFFF | Text on dark |
| onDarkMuted | #B9AED6 | Secondary text on dark |
| glass | #14FFFFFF | Frosted card fill on dark (white 8 %) |
| glassBorder | #26FFFFFF | Frosted card border on dark (white 15 %) |
| night (gradient) | #2A1752 → #140B26 (top → bottom) | Dark-screen background |
| error / errorBg | #C2415A / #FBE9ED | Errors (writing errors, wrong answers, field errors) |
| warning / warningBg | #B7791F / #FBF1DE | Writing warnings |
| success / successBg | #2E8B6B / #E3F3EC | Correct answers, success |
| blush | #E9A9C8 | Mascot cheeks and tongue only |

CEFR level badges (purple ramp, one function `levelFill(level)` + `levelText(level)`):
A1 lilacSoft/primary · A2 #DDD1F7/primary · B1 lilac/primary · B2 violet/onDark · C1 primary/onDark.

### 2.2 Typography — `app_text.dart` (`AppText`), font family `PlusJakartaSans` (weights 400–800, bundled in `assets/fonts/`)
| Token | Size / line height | Weight | Letter spacing | Use |
|---|---|---|---|---|
| display | 34 / 40 | 800 | -0.8 | Welcome, big result titles |
| h1 | 28 / 34 | 700 | -0.5 | Screen titles |
| h2 | 22 / 28 | 700 | -0.3 | Section and card titles |
| h3 | 18 / 24 | 600 | -0.2 | Sub-sections, app bar titles |
| stat | 30 / 36 | 700 | -0.5 | Big numbers (tabular figures) |
| bodyLg | 17 / 26 | 400 | 0 | Intro text, writing editor |
| body | 15 / 22 | 400 | 0 | Default text |
| bodySm | 13 / 18 | 400 | 0 | Secondary text |
| label | 15 / 20 | 600 | 0 | Buttons |
| labelSm | 12 / 16 | 600 | 0.3 | Chips, badges, tabs |
| caption | 12 / 16 | 500 | 0 | Helper text, timestamps |
| overline | 11 / 14 | 700 | 1.2 | UPPERCASE section labels |
Default text colour `ink` (light) / `onDark` (dark). Map onto Flutter `TextTheme` so plain widgets match.

### 2.3 Spacing — `app_spacing.dart` (`AppSpacing`)
xxs 4 · xs 8 · sm 12 · md 16 · lg 20 · xl 24 · xxl 32 · xxxl 40 · huge 48.
Screen side padding 20. Gap between form fields 16. Gap between sections 32.

### 2.4 Radius — `app_radius.dart` (`AppRadius`)
sm 10 · md 14 (inputs) · button 16 · lg 20 (cards) · xl 28 (sheets, nav bar) · pill 999.

### 2.5 Shadows — `app_shadows.dart` (`AppShadows`)
Only one: `soft` = BoxShadow(color #0F1A1030, blur 20, offset (0, 6)). No Material elevation shadows. No chunky/3D shadows.

### 2.6 Motion — `app_motion.dart` (`AppMotion`)
Durations: instant 100 · fast 180 · base 260 · slow 400 · mascot 600 · celebrate 900 ms.
Curves: standard easeOutCubic · exit easeInCubic · pop easeOutBack.
Patterns: page push = fade + 24 px slide (slow, standard); tab switch = fade-through; list/card entrance =
fade + 16 px up, staggered 50 ms, first open only; progress = animated width/sweep (slow); button press = scale 0.97 + opacity 0.9 (instant).
Respect "remove animations" (MediaQuery.disableAnimations): fades only, no loops, no confetti.
Quiz screens are calm: no celebration, no mascot movement during the quiz.

### 2.7 Theme — `app_theme.dart`
`AppTheme.light()` builds one ThemeData from the tokens (ColorScheme, TextTheme, AppBar, buttons, inputs,
cards, chips, snackbar, progress, dialogs, sheets, tabs, checkbox). Dark screens use `BfDarkScaffold` + `onDark` widget options, not a second theme.

## 3. Shared components — `lib/core/widgets/` (prefix `Bf`, all exported from `widgets.dart`)
| Component | Behaviour |
|---|---|
| BfButton | Variants: primary (primary fill, white), light (lilac fill, midnight text — main action on dark), secondary (outlined; glass border on dark), ghost (text only: violet / lilac on dark), danger. Height 54, radius 16. Press: scale 0.97 + opacity 0.9. Loading: 3 fading dots, taps ignored. Disabled: lilacSoft / glass. Optional icon, `expand`, `onDark`. Light haptic on primary/light. |
| BfCard | White, radius 20, divider border, soft shadow. `onDark` = glass fill + glassBorder, no shadow. Optional `color` override and `onTap`. |
| BfTextField | Label above (labelSm). Fill mist → white on focus, violet 1.5 px focus border, error border + message. Password eye toggle. `onDark` = glass fill, glassBorder, lilac focus, white text. Optional `focusNode`, `prefixIcon`. |
| BfCodeInput | 6 boxes for email codes. Auto-advance, backspace goes back, paste of 6 digits fills all, `onCompleted(code)`, error state (shake + error border), `onDark` support. |
| BfStatTile | Title (overline), big value (stat), optional icon in a lilacSoft square, caption. `highlight` = primary fill with white text. |
| BfProgressBar | Height 8, pill, track lilacSoft / glass, fill violet / lilac, animated. |
| BfProgressRing | Circular progress with centre label (e.g. daily goal), animated sweep, violet on lilacSoft. |
| BfLevelBadge | CEFR pill on the purple ramp. |
| BfChip | lilacSoft pill; selected = primary with white text. |
| BfSectionHeader | Overline label + h2 title + optional trailing text button ("See all"). |
| BfListTile | Leading icon in a lilacSoft rounded square, title, subtitle, trailing (chevron/badge/text), tap. |
| BfBackButton / bfAppBar | Round 42 px back button (white + soft shadow, or glass on dark), centred h3 title, `onDark`. |
| BfDarkScaffold | Scaffold with the night gradient background, SafeArea, optional decorative soft lilac glow circles. |
| BfLoading / BfEmptyState / BfErrorState | Spinner + text; mascot (sleep) + title + message + action; mascot (sad) + "Try again". |
| showBfSnackBar | Midnight floating snackbar, lilac icon, optional Retry, success variant. |
Add a new shared widget only when at least two screens need it; otherwise keep it inside the feature's `widgets/` folder.

## 4. Mascot — `lib/core/mascot/bf_mascot.dart`
Same code-drawn character and moods (idle, wave, lookAtField, coverEyes, thinking, happy, sad, celebrate, sleep).
Colours: body violet, outlines/pupils ink, eyelid primary, cheeks/tongue blush, confetti lilac/white/violet/lilacSoft/blush.
`BfMascot.animate = false` in tests. Where it appears:
splash (idle), onboarding (wave/thinking/happy), welcome (wave), login/register (lookAtField while typing email/name, coverEyes on password),
verify code (lookAtField), forgot/reset (thinking), AI waiting (thinking), empty states (sleep), errors (sad),
results: pass (celebrate), fail (sad), home header (small idle). Never during a running quiz except small idle.

## 5. App flow
```
Splash (restores session)
├─ logged out → Onboarding (3 slides, first launch) → Welcome → Register (name, email, password, 18+) → Verify code ─┐
│                                                   └→ Login ─→ Forgot password → Reset (code + new password)      │
├─ logged in, setup not done → Setup: goal → daily time → Placement intro → Placement test → Placement result ──────┤
└─ logged in, setup done ──────────────────────────────────────────────────────────────────────────────────────────┘
   → App shell: floating bottom nav (Home · Learn · Practice · Peers · Progress); Profile from the Home avatar
```
Bottom nav: floating pill, midnight fill, radius 28, 16 px from the sides; inactive icons onDarkMuted; active tab = lilac pill behind the icon + label. Hidden on full-screen flows (quiz, placement, lesson, chat, recording).

## 6. Screen inventory (R = real backend, D = demo data, S = saved in Supabase user_metadata)
| Area | Screens | Data |
|---|---|---|
| Start | Splash · Onboarding (3 slides) · Welcome | Static |
| Auth | Login · Register (18+ checkbox) · Verify code · Forgot · Reset · Password changed | R |
| Setup | Goal (exam, job, travel, daily conversation, study) · Daily time (5/10/15/20 min) | S |
| Placement | Intro · Vocabulary section · Grammar section · Short writing · Speaking/pronunciation section (record UI) · Result (CEFR band per skill + recommended start) | D |
| Home | Header (greeting, avatar → Profile, small mascot) · Daily goal ring · Continue learning card · Today's plan (tasks from the adaptive plan) · Skills overview (5 skills with level) · Recent activity (last writing) · Quick practice | R (learning, writing) + D |
| Learn | Band path (A1→C1, levels done/current/locked) · Level detail · Lesson (teach + exercises) · Lesson complete · Level quiz (anti-cheat, existing logic) · Checkpoint test · Quiz result (pass/fail, weak topics) | R + D content |
| Practice hub | Cards: Writing · AI Speaking · Pronunciation coach | — |
| Writing | Topic (random/own) · Editor · Feedback (underlines, issue sheet) · Corrected text · History | R |
| AI Speaking | Topics/scenarios · Conversation (AI messages, record button, live transcript) · Session feedback (fluency, grammar, vocabulary, pronunciation, explainable tips) · History | D |
| Pronunciation coach | Weak sounds list · Drill (word/sentence, listen via TTS, record) · Word- and sound-level feedback · Progress | D |
| Peers | Scenarios (interview, classroom, customer dealing) · Find a partner (preferences) · Searching (with cold-start fallback: practise with AI instead) · Text chat room (scenario card, timer, end) · Post-session report (5 skills, mistakes, examples, tips) · Report user · Block user · Session history | D |
| Progress | Skill profile (5 skills) · Weaknesses (top topics with examples) · Adaptive learning plan (tasks linked to weaknesses) · Activity history · Challenges & streak (calm purple style) | R (writing) + D |
| Profile | Account (name, email) · Levels · Learning preferences (goal, daily time) · Notifications · Privacy & safety (blocked users, data & audio consent, delete account request) · Help & about · Log out · Developer section (debug builds only: server health) | R/S + D |

The five skills, used everywhere (one list in `lib/core/constants/skills.dart`):
Vocabulary · Grammar · Writing · Speaking · Pronunciation.

## 7. Data rules
- Real features keep their existing repositories and ApiClient (token interceptor). Do not change API calls.
- Demo features: an abstract repository + `Demo…Repository` in `features/<feature>/data/`, with realistic data and small artificial delays,
  so connecting a real API later means adding one `Api…Repository` class only. No demo values inside widgets.
- Profile setup (goal, daily minutes, setup_done) is saved in Supabase `user_metadata` through `AuthService`.
- Recording/microphone: no audio packages yet; speaking screens show the full record UI with an animated waveform driven by demo data.

## 8. Folder structure
```
lib/
  main.dart
  core/
    theme/        app_colors, app_text, app_spacing, app_radius, app_shadows, app_motion, app_theme
    widgets/      bf_*.dart + widgets.dart (barrel)
    mascot/       bf_mascot.dart
    constants/    skills.dart (and other app-wide constants)
    api_client.dart, config.dart, speaker.dart, screen_protection.dart
  features/<feature>/
    data/         models, repository (abstract + Api + Demo)
    screens/      one file per screen
    widgets/      widgets used only by this feature
features: auth, onboarding, setup, placement, shell, home, learning, quiz, practice, writing, speaking,
          pronunciation, peers, progress, profile
test/            <feature>_test.dart (widget/unit tests with fake or demo repositories)
```
When a step redesigns an existing feature, move its files into this structure and update imports and tests.

## 9. Code rules
- No hard-coded colours, sizes, radius, fonts or durations: tokens only.
- Screens are built from Bf widgets; plain Material widgets only for layout.
- Widget files under ~250 lines; extract sub-widgets into the feature's `widgets/`.
- Keep business logic, repositories, AuthService, ApiClient and the quiz anti-cheat rules unchanged.
- No new packages without approval.

## 10. Tests
- Widget tests use fake/demo repositories; never real network or Supabase.
- Set `BfMascot.animate = false` in tests; avoid `pumpAndSettle` with looping animations.
- Each step keeps all existing tests passing and adds tests for its new screens.
