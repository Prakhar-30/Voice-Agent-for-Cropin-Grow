import 'package:flutter/material.dart';

/// Single place that maps every Cropin Grow pictogram to an icon.
///
/// The production app ships its own outline SVG set. Until those assets are
/// dropped into `assets/icons/`, the closest Material *outlined* glyphs are
/// used so the line weight and style match. Swap an entry here and the whole
/// app (including the voice agent) follows.
class GrowIcons {
  GrowIcons._();

  // Bottom navigation
  static const home = Icons.home_outlined;
  static const farmers = Icons.person_outline;
  static const assets = Icons.texture; // hatched plot square
  static const tasks = Icons.assignment_outlined;
  static const reports = Icons.insert_chart_outlined;

  // App bar
  static const menu = Icons.menu;
  static const back = Icons.arrow_back;
  static const search = Icons.search;
  static const qr = Icons.qr_code_scanner;
  static const bell = Icons.notifications_none;
  static const phone = Icons.call;
  static const close = Icons.close;
  static const mic = Icons.mic_none;
  static const micActive = Icons.mic;
  static const keyboard = Icons.keyboard_outlined;
  static const stop = Icons.stop;

  // List controls
  static const sort = Icons.unfold_more;
  static const filter = Icons.filter_alt_outlined;
  static const chevronRight = Icons.chevron_right;
  static const chevronDown = Icons.keyboard_arrow_down;
  static const chevronUp = Icons.keyboard_arrow_up;
  static const plotSquare = Icons.crop_square;

  // Asset detail quick actions
  static const areaAudit = Icons.share_location_outlined;
  static const geoTag = Icons.location_on_outlined;
  static const plotDetails = Icons.edit_note_outlined;
  static const reEstimate = Icons.scale_outlined;
  static const raiseAlert = Icons.add_alert_outlined;
  static const takePhotos = Icons.add_a_photo_outlined;
  static const gallery = Icons.photo_library_outlined;
  static const seedInput = Icons.spa_outlined;
  static const cropStage = Icons.grass_outlined;
  static const direction = Icons.directions_outlined;
  static const rootTrace = Icons.timeline_outlined;
  static const refreshTasks = Icons.assignment_returned_outlined;
  static const closeAsset = Icons.disabled_by_default_outlined;
  static const sowing = Icons.eco_outlined;

  // History row
  static const alertHistory = Icons.error_outline;
  static const weatherAlert = Icons.cloud_outlined;

  // Forms
  static const camera = Icons.photo_camera;
  static const cameraAdd = Icons.add_a_photo_outlined;
  static const upload = Icons.cloud_upload_outlined;
  static const calendar = Icons.calendar_today_outlined;
  static const location = Icons.my_location;
  static const autoDetect = Icons.document_scanner_outlined;
  static const sparkle = Icons.auto_awesome;
  static const arrowForward = Icons.arrow_forward;
  static const addPerson = Icons.person_add_alt_outlined;
  static const selectPerson = Icons.how_to_reg_outlined;
  static const selectCursor = Icons.ads_click;

  // Reports
  static const folder = Icons.folder_outlined;
  static const file = Icons.insert_drive_file_outlined;

  // Intelligence
  static const satellite = Icons.satellite_alt_outlined;
  static const yieldGrowth = Icons.stacked_bar_chart;
  static const advisory = Icons.water_drop_outlined;
  static const cloud = Icons.cloud;

  // Status
  static const info = Icons.info;
  static const noTask = Icons.content_paste_off_outlined;
  static const check = Icons.check_circle;
  static const doubtful = Icons.help;
  static const missing = Icons.radio_button_unchecked;
}
