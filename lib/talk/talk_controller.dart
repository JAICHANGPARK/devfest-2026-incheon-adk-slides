import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../world/conference_room.dart';
import '../world/data_center_room.dart';
import '../world/desk_scene.dart';
import '../world/districts.dart';
import '../world/flight.dart';
import '../world/math_helpers.dart';
import '../world/shot.dart';
import '../world/space_station_scene.dart';
import 'intro_slides.dart';
import 'talk_models.dart';
import 'talk_sections.dart';

/// State machine driving the 3D presentation across sections, stops, and beats.
class TalkController extends ChangeNotifier {
  TalkController(this.host, {List<TalkSection>? sections})
    : sections = sections ?? buildTalkSections() {
    _applyCurrentBeat(cut: true);
  }

  final CameraFlightHost host;
  final List<TalkSection> sections;

  int _sectionIndex = 0;
  int _stopIndex = 0;
  int _beatIndex = 0;
  bool _blank = false;
  bool _overview = false;
  bool _helpVisible = false;
  bool _notesVisible = false;
  bool? _livePanelOverride;
  String? _pendingLivePrompt;
  double _beatElapsed = 0.0;
  bool _animateDeepDiveZoom = false;
  bool _animateConferenceExit = false;
  bool _animateDataCenterZoom = false;
  bool _animateDataCenterExit = false;
  bool _animateSpaceEntry = false;
  bool _animateSpaceZoom = false;
  bool _animateSpaceExit = false;
  double _hudFadeStart = 0.0;
  double _hudFadeEnd = 0.0;
  String? _lastAppliedStopId;
  int _exitDeepDivePage = 4;
  SlideOverlayMode? _lastAppliedMode;
  Shot? _lastAppliedShot;
  int _lastDeepDivePage = 0;

  int get sectionIndex => _sectionIndex;
  int get stopIndex => _stopIndex;
  int get beatIndex => _beatIndex;
  bool get isBlank => _blank;
  bool get isOverview => _overview;
  bool get helpVisible => _helpVisible;
  bool get notesVisible => _notesVisible;
  String? get pendingLivePrompt => _pendingLivePrompt;
  double get beatElapsed => _beatElapsed;

  TalkSection get section => sections[_sectionIndex];
  TalkStop get stop => section.stops[_stopIndex];
  TalkBeat get beat => stop.beats[_beatIndex];
  TalkCard get card => beat.cardOverride ?? stop.card;

  bool get showLivePanel => _livePanelOverride ?? beat.showLivePanel;
  bool get isIntro2d =>
      !_overview && beat.overlayMode == SlideOverlayMode.intro2d;
  bool get isDeskReveal =>
      !_overview && beat.overlayMode == SlideOverlayMode.deskReveal;
  bool get isDeepDive2d =>
      !_overview && beat.overlayMode == SlideOverlayMode.deepDive2d;
  bool get isLocalLlmStudio2d =>
      !_overview && beat.overlayMode == SlideOverlayMode.localLlmStudio2d;
  bool get isAdkWebStudio2d =>
      !_overview && beat.overlayMode == SlideOverlayMode.adkWebStudio2d;
  bool get isDeskClosing =>
      !_overview && beat.overlayMode == SlideOverlayMode.deskClosing;

  /// Target normalized Data Center operator laptop lid opening (`0.0` closed -> `1.0` open).
  double get dataCenterLidOpenProgress {
    if (isLocalLlmStudio2d) return 1.0;
    if (_animateDataCenterExit) {
      return 1.0 - smoothstep(0.9, 1.8, _beatElapsed);
    }
    if (!_overview && beat.district == DistrictId.dataCenter) {
      if (_beatIndex > 0) return 1.0;
      return smoothstep(0.55, 1.85, _beatElapsed);
    }
    return 0.0;
  }

  /// Target normalized laptop lid closure (`0.0` open -> `1.0` flat closed)
  /// during the closing finale beat.
  double get laptopLidCloseProgress =>
      isDeskClosing ? smoothstep(1.8, 3.0, _beatElapsed) : 0.0;

  /// Opacity (`0..1`) of the clean sign-off banner shown after the laptop closes.
  double get closingBannerOpacity =>
      isDeskClosing ? smoothstep(2.85, 3.55, _beatElapsed) : 0.0;

  /// Normalized time-of-day progress across the entire talk (`0.0` morning ->
  /// `0.5` midday -> `0.75` golden hour sunset -> `1.0` festival night).
  double get dayProgress {
    if (isIntro2d) return 0.0;
    const sectionStops = <List<double>>[
      [0.06, 0.12],
      [0.20, 0.26],
      [0.34, 0.40, 0.46],
      [0.50, 0.54, 0.58, 0.62, 0.66],
      [0.72],
      [0.80, 0.86],
      [0.92, 0.96],
      [0.98, 1.00],
    ];
    if (_sectionIndex < 0 || _sectionIndex >= sectionStops.length) {
      return 0.5;
    }
    final stops = sectionStops[_sectionIndex];
    final idx = _stopIndex.clamp(0, stops.length - 1);
    return stops[idx];
  }

  /// Opacity (`0..1`) of the full-screen 2D opening canvas.
  double get introFadeOpacity {
    if (_overview) return 0.0;
    return switch (beat.overlayMode) {
      SlideOverlayMode.intro2d => 1.0,
      SlideOverlayMode.deskReveal =>
        1.0 - smoothstep(0.0, 0.34, _beatElapsed),
      SlideOverlayMode.none ||
      SlideOverlayMode.deepDive2d ||
      SlideOverlayMode.localLlmStudio2d ||
      SlideOverlayMode.adkWebStudio2d ||
      SlideOverlayMode.deskClosing => 0.0,
    };
  }

  /// Active deep-dive slide page (`0..3`), holding the outgoing page while
  /// pulling out of the 3D conference monitor toward Page 14.
  int get activeDeepDivePage =>
      _animateConferenceExit ? _exitDeepDivePage : beat.deepDivePage;

  /// Opacity (`0..1`) of the full-bleed 2D architecture deep-dive slides.
  ///
  /// Cross-fades in after zooming into the conference monitor on room entry,
  /// and cross-fades out back onto the monitor when pulling out toward Page 14.
  double get deepDiveFadeOpacity {
    if (_overview) return 0.0;
    if (_animateConferenceExit) {
      return 1.0 - smoothstep(0.0, 0.38, _beatElapsed);
    }
    if (beat.overlayMode != SlideOverlayMode.deepDive2d) {
      return 0.0;
    }
    if (_animateDeepDiveZoom) {
      return smoothstep(3.15, 3.60, _beatElapsed);
    }
    return 1.0;
  }

  /// Opacity (`0..1`) of the full-screen Local Gemma 4 + Web Search studio app
  /// after zooming into the opened Data Center operator laptop.
  double get localStudioFadeOpacity {
    if (_overview) return 0.0;
    if (_animateDataCenterExit) {
      return 1.0 - smoothstep(0.0, 0.36, _beatElapsed);
    }
    if (beat.overlayMode != SlideOverlayMode.localLlmStudio2d) {
      return 0.0;
    }
    if (_animateDataCenterZoom) {
      return smoothstep(1.35, 1.75, _beatElapsed);
    }
    return 1.0;
  }

  /// Opacity (`0..1`) of the full-screen Orbital `adk web` Monitor studio
  /// after zooming into the main bridge console screen.
  double get adkWebStudioFadeOpacity {
    if (_overview) return 0.0;
    if (_animateSpaceExit) {
      return 1.0 - smoothstep(0.0, 0.36, _beatElapsed);
    }
    if (beat.overlayMode != SlideOverlayMode.adkWebStudio2d) {
      return 0.0;
    }
    if (_animateSpaceZoom) {
      return smoothstep(1.35, 1.75, _beatElapsed);
    }
    return 1.0;
  }

  /// Opacity (`0..1`) of the left-side HUD card and world pins, delayed while
  /// flying across districts or into/out of 3D interiors.
  double get hudCardOpacity {
    if (_hudFadeEnd > _hudFadeStart) {
      return smoothstep(_hudFadeStart, _hudFadeEnd, _beatElapsed);
    }
    return 1.0;
  }

  /// Opacity (`0..1`) of the 3D chrome (top progress bar & bottom breadcrumb).
  double get chromeOpacity {
    if (isIntro2d) return 0.0;
    if (isDeskReveal) return smoothstep(1.8, 2.7, _beatElapsed);
    if (isDeskClosing) return 1.0 - smoothstep(2.0, 3.0, _beatElapsed);
    return 1.0;
  }

  int get activeIntroPage => isDeskReveal ? IntroSlides.count - 1 : beat.introPage;
  double get introSlideTime => isDeskReveal ? 999.0 : _beatElapsed;

  /// Immediately settles beat-local 2D animations and reveal transitions for export.
  void settleForCapture() {
    _beatElapsed = math.max(6.0, _hudFadeEnd + 0.5);
    host.setDayProgress(dayProgress);
    host.setLaptopLidClose(laptopLidCloseProgress);
    host.setDataCenterLidOpen(dataCenterLidOpenProgress);
    notifyListeners();
  }

  /// Advances beat-local animation clock (2D sketch drawing, reveal fade, and
  /// finale laptop lid closure).
  void tick(double dt) {
    final active = beat.overlayMode;
    final inDataCenter = beat.district == DistrictId.dataCenter;
    final hasHudFade = _hudFadeEnd > _hudFadeStart && _beatElapsed < _hudFadeEnd;
    if ((active == SlideOverlayMode.none &&
            !_animateConferenceExit &&
            !_animateDataCenterExit &&
            !_animateSpaceEntry &&
            !_animateSpaceExit &&
            !hasHudFade &&
            !inDataCenter) ||
        (active == SlideOverlayMode.deepDive2d && !_animateDeepDiveZoom) ||
        (active == SlideOverlayMode.localLlmStudio2d && !_animateDataCenterZoom) ||
        (active == SlideOverlayMode.adkWebStudio2d && !_animateSpaceZoom) ||
        _overview) {
      return;
    }
    if (_beatElapsed < math.max(5.0, _hudFadeEnd + 0.1)) {
      _beatElapsed += dt;
      if (active == SlideOverlayMode.deskClosing) {
        host.setLaptopLidClose(laptopLidCloseProgress);
      }
      if (inDataCenter || _animateDataCenterExit) {
        host.setDataCenterLidOpen(dataCenterLidOpenProgress);
      }
      notifyListeners();
    }
  }

  /// Total number of beats across the entire deck.
  int get totalBeats => sections.fold<int>(
    0,
    (sum, sec) =>
        sum + sec.stops.fold<int>(0, (s, st) => s + st.beats.length),
  );

  /// 0-based global beat index across all sections.
  int get globalBeatIndex {
    var idx = 0;
    for (var s = 0; s < _sectionIndex; s++) {
      for (final st in sections[s].stops) {
        idx += st.beats.length;
      }
    }
    for (var k = 0; k < _stopIndex; k++) {
      idx += section.stops[k].beats.length;
    }
    return idx + _beatIndex;
  }

  /// Advances one beat, stop, or section forward.
  void next() {
    if (_blank) {
      _blank = false;
      notifyListeners();
      return;
    }
    _overview = false;
    _livePanelOverride = null;

    if (_beatIndex + 1 < stop.beats.length) {
      _beatIndex++;
    } else if (_stopIndex + 1 < section.stops.length) {
      _stopIndex++;
      _beatIndex = 0;
    } else if (_sectionIndex + 1 < sections.length) {
      _sectionIndex++;
      _stopIndex = 0;
      _beatIndex = 0;
    } else {
      return;
    }
    _applyCurrentBeat(back: false);
  }

  /// Steps one beat, stop, or section backward.
  void back() {
    if (_blank) {
      _blank = false;
      notifyListeners();
      return;
    }
    _overview = false;
    _livePanelOverride = null;

    if (_beatIndex > 0) {
      _beatIndex--;
    } else if (_stopIndex > 0) {
      _stopIndex--;
      _beatIndex = stop.beats.length - 1;
    } else if (_sectionIndex > 0) {
      _sectionIndex--;
      _stopIndex = section.stops.length - 1;
      _beatIndex = stop.beats.length - 1;
    } else {
      return;
    }
    _applyCurrentBeat(back: true);
  }

  /// Jumps directly to section [index] (`0..sections.length - 1`).
  void jumpToSection(int index) {
    final target = index.clamp(0, sections.length - 1);
    _blank = false;
    _overview = false;
    _livePanelOverride = null;
    _sectionIndex = target;
    _stopIndex = 0;
    _beatIndex = 0;
    _applyCurrentBeat(back: false);
  }

  /// Jumps to stop [stopIdx] inside the current section.
  void jumpToStop(int stopIdx) {
    final target = stopIdx.clamp(0, section.stops.length - 1);
    _blank = false;
    _overview = false;
    _livePanelOverride = null;
    _stopIndex = target;
    _beatIndex = 0;
    _applyCurrentBeat(back: false);
  }

  /// Jumps directly to [beatIdx] inside the active stop.
  void jumpToBeat(int beatIdx) {
    final target = beatIdx.clamp(0, stop.beats.length - 1);
    final movingBack = target < _beatIndex;
    _blank = false;
    _overview = false;
    _livePanelOverride = null;
    _beatIndex = target;
    _applyCurrentBeat(back: movingBack);
  }

  /// Jumps to the first beat of the current section.
  void firstInSection() => jumpToStop(0);

  /// Jumps to the last stop of the current section.
  void lastInSection() => jumpToStop(section.stops.length - 1);

  /// Jumps directly to a 0-based global beat index across the deck.
  void jumpToGlobalBeat(int globalIndex) {
    final target = globalIndex.clamp(0, totalBeats - 1);
    final movingBack = target < globalBeatIndex;
    var remaining = target;
    for (var s = 0; s < sections.length; s++) {
      final stops = sections[s].stops;
      for (var st = 0; st < stops.length; st++) {
        final count = stops[st].beats.length;
        if (remaining < count) {
          _blank = false;
          _overview = false;
          _livePanelOverride = null;
          _sectionIndex = s;
          _stopIndex = st;
          _beatIndex = remaining;
          _applyCurrentBeat(back: movingBack);
          return;
        }
        remaining -= count;
      }
    }
  }

  /// Toggles projector blackout mode (`B` or `.`).
  void toggleBlank() {
    _blank = !_blank;
    notifyListeners();
  }

  /// Flies up to the aerial overview map (or back to the active beat shot).
  void toggleOverview() {
    _blank = false;
    _overview = !_overview;
    if (_overview) {
      host.flyTo(overviewCityShot, fly: 1.5);
    } else {
      host.flyTo(beat.shot, fly: 1.4, back: true);
    }
    notifyListeners();
  }

  /// Manually toggles the embedded `flutter_adk` live demo drawer (`L`).
  void toggleLivePanel() {
    _blank = false;
    _livePanelOverride = !showLivePanel;
    notifyListeners();
  }

  /// Ensures the embedded `flutter_adk` live demo drawer is open.
  void openLivePanel() {
    _blank = false;
    _livePanelOverride = true;
    notifyListeners();
  }

  /// Toggles keyboard shortcut reference (`H`).
  void toggleHelp() {
    _helpVisible = !_helpVisible;
    notifyListeners();
  }

  /// Toggles the in-app presenter notes teleprompter drawer (`N`).
  void toggleNotes() {
    _notesVisible = !_notesVisible;
    notifyListeners();
  }

  /// Consumes any preset prompt queued by the newly entered beat.
  String? takePendingLivePrompt() {
    final p = _pendingLivePrompt;
    _pendingLivePrompt = null;
    return p;
  }

  void _applyCurrentBeat({bool back = false, bool cut = false}) {
    final active = beat;
    _beatElapsed = 0.0;
    final leavingConference =
        !cut &&
        !back &&
        _lastAppliedMode == SlideOverlayMode.deepDive2d &&
        active.overlayMode == SlideOverlayMode.none &&
        active.district == DistrictId.entryGate;
    final leavingDataCenter =
        !cut &&
        !back &&
        _lastAppliedMode == SlideOverlayMode.localLlmStudio2d &&
        active.overlayMode == SlideOverlayMode.none;
    final leavingSpaceStation =
        !cut &&
        !back &&
        _lastAppliedMode == SlideOverlayMode.adkWebStudio2d &&
        active.overlayMode == SlideOverlayMode.none;
    _animateConferenceExit = leavingConference;
    _animateDeepDiveZoom = active.useConferenceZoomFlight && !cut && !back;
    _animateDataCenterExit = leavingDataCenter;
    _animateDataCenterZoom = active.useDataCenterZoomFlight && !cut && !back;
    _animateSpaceEntry = active.useSpaceEntryFlight && !cut && !back;
    _animateSpaceExit = leavingSpaceStation;
    _animateSpaceZoom = active.useSpaceZoomFlight && !cut && !back;
    if (leavingConference) {
      _exitDeepDivePage = _lastDeepDivePage;
      host.setConferenceMonitorPage(_exitDeepDivePage);
    } else if (active.overlayMode == SlideOverlayMode.deepDive2d) {
      host.setConferenceMonitorPage(active.deepDivePage);
    }
    host.setActiveDistrict(active.district);
    host.setDayProgress(dayProgress);
    host.setLaptopLidClose(laptopLidCloseProgress);
    host.setDataCenterLidOpen(dataCenterLidOpenProgress);
    _hudFadeStart = 0.0;
    _hudFadeEnd = 0.0;
    if (active.useDeskRevealFlight && !cut && !back) {
      host.flyCurve(DeskScene.computeRevealShot, duration: active.fly);
    } else if (_animateDeepDiveZoom) {
      host.flyCurve(ConferenceRoomScene.computeEntryShot, duration: active.fly);
    } else if (leavingConference) {
      _hudFadeStart = 2.65;
      _hudFadeEnd = 3.25;
      host.flyCurve(
        (p) => ConferenceRoomScene.computeExitShot(p, active.shot),
        duration: 3.4,
      );
    } else if (active.useDataCenterEntryFlight && !cut && !back) {
      _hudFadeStart = math.max(0.25, active.fly - 0.55);
      _hudFadeEnd = active.fly;
      final fromShot = _lastAppliedShot ?? active.shot;
      host.flyCurve(
        (p) => DataCenterRoomScene.computeEntryShot(p, fromShot),
        duration: active.fly,
      );
    } else if (_animateDataCenterZoom) {
      host.flyCurve(
        DataCenterRoomScene.computeLaptopZoomShot,
        duration: active.fly,
      );
    } else if (leavingDataCenter) {
      _hudFadeStart = 2.4;
      _hudFadeEnd = 3.0;
      host.flyCurve(
        (p) => DataCenterRoomScene.computeExitShot(p, active.shot),
        duration: 3.1,
      );
    } else if (active.useSpaceEntryFlight && !cut && !back) {
      _hudFadeStart = math.max(0.5, active.fly - 0.75);
      _hudFadeEnd = active.fly;
      final fromShot = _lastAppliedShot ?? active.shot;
      host.flyCurve(
        (p) => SpaceStationScene.computeEntryShot(p, fromShot),
        duration: active.fly,
      );
    } else if (_animateSpaceZoom) {
      host.flyCurve(
        SpaceStationScene.computeMonitorZoomShot,
        duration: active.fly,
      );
    } else if (leavingSpaceStation) {
      _hudFadeStart = 5.65;
      _hudFadeEnd = 6.35;
      host.flyCurve(
        (p) => SpaceStationScene.computeExitShot(p, active.shot),
        duration: 6.4,
      );
    } else {
      final instant =
          cut ||
          (active.overlayMode == SlideOverlayMode.intro2d &&
              !back);
      if (!instant &&
          active.overlayMode == SlideOverlayMode.none &&
          active.showCard) {
        final fromShot = _lastAppliedShot;
        final movedStop =
            _lastAppliedStopId != null && _lastAppliedStopId != stop.id;
        final travelDist =
            fromShot == null ? 0.0 : (active.shot.eye - fromShot.eye).length;
        if (movedStop || travelDist > 12.0) {
          final dur = fromShot == null
              ? active.fly
              : Flight(fromShot, active.shot, fly: active.fly, back: back)
                    .duration;
          if (dur > 0.45) {
            final fadeSpan = back ? 0.40 : 0.55;
            _hudFadeStart = (dur - fadeSpan).clamp(0.15, dur - 0.10);
            _hudFadeEnd = dur;
          }
        }
      }
      host.flyTo(active.shot, fly: active.fly, back: back, cut: instant);
    }
    _lastAppliedStopId = stop.id;
    _lastAppliedMode = active.overlayMode;
    _lastAppliedShot = active.shot;
    _lastDeepDivePage = active.deepDivePage;
    _pendingLivePrompt = active.livePresetPrompt;
    notifyListeners();
  }
}
