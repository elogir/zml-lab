import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Central registry of the (few) icons the app uses, so the icon set is a
/// one-line swap and call sites read semantically.
abstract final class AppIcons {
  // Navigation
  static const IconData machines = LucideIcons.monitor;
  static const IconData savedBenchmarks = LucideIcons.chartColumnBig;
  static const IconData grid = LucideIcons.layoutGrid;
  static const IconData chart = LucideIcons.chartLine;
  static const IconData settings = LucideIcons.settings;
  static const IconData collapseSidebar = LucideIcons.panelLeft;
  static const IconData chevronRight = LucideIcons.chevronRight;
  static const IconData chevronLeft = LucideIcons.chevronLeft;
  static const IconData chevronDown = LucideIcons.chevronDown;
  static const IconData back = LucideIcons.chevronLeft;

  // Actions
  static const IconData add = LucideIcons.plus;
  static const IconData minus = LucideIcons.minus;
  static const IconData play = LucideIcons.play;
  static const IconData close = LucideIcons.x;
  static const IconData delete = LucideIcons.trash2;
  static const IconData undo = LucideIcons.undo2;
  static const IconData terminal = LucideIcons.terminal;
  static const IconData benchmark = LucideIcons.gauge;
  static const IconData send = LucideIcons.arrowRight;
  static const IconData kill = LucideIcons.square;
  static const IconData perf = LucideIcons.zap;
  static const IconData benchmarkTool = LucideIcons.flaskConical;
  static const IconData download = LucideIcons.download;
  static const IconData upload = LucideIcons.upload;
  static const IconData restart = LucideIcons.rotateCw;
  static const IconData copy = LucideIcons.copy;
  static const IconData edit = LucideIcons.pencil;
  static const IconData check = LucideIcons.check;
  static const IconData save = LucideIcons.bookmark;
  static const IconData warning = LucideIcons.triangleAlert;
  static const IconData more = LucideIcons.ellipsis;
  static const IconData folder = LucideIcons.folderOpen;
  static const IconData apiKey = LucideIcons.keyRound;
  static const IconData reveal = LucideIcons.eye;
  static const IconData conceal = LucideIcons.eyeOff;

  // Terminal multiplexer chrome
  static const IconData splitHorizontal = LucideIcons.columns2;
  static const IconData splitVertical = LucideIcons.rows3;
  static const IconData web = LucideIcons.globe;
  static const IconData fullscreen = LucideIcons.maximize2;
  static const IconData exitFullscreen = LucideIcons.minimize2;

  // Web view chrome
  static const IconData toBottom = LucideIcons.arrowDown;
  static const IconData navBack = LucideIcons.arrowLeft;
  static const IconData navForward = LucideIcons.arrowRight;
  static const IconData refresh = LucideIcons.rotateCw;
  static const IconData search = LucideIcons.search;
  static const IconData findPrev = LucideIcons.chevronUp;
  static const IconData findNext = LucideIcons.chevronDown;

  // Theme modes
  static const IconData themeSystem = LucideIcons.monitor;
  static const IconData themeLight = LucideIcons.sun;
  static const IconData themeDark = LucideIcons.moon;

  // Saved runs: browsing and comparing
  static const IconData cards = LucideIcons.layoutGrid;
  static const IconData table = LucideIcons.rows3;
  static const IconData sort = LucideIcons.arrowUpDown;
  static const IconData sortAscending = LucideIcons.arrowUp;
  static const IconData sortDescending = LucideIcons.arrowDown;
  static const IconData compare = LucideIcons.gitCompareArrows;
  static const IconData model = LucideIcons.box;
  static const IconData clearFilters = LucideIcons.funnelX;

  // Machine details
  static const IconData gpu = LucideIcons.cpu;
  static const IconData memory = LucideIcons.memoryStick;
  static const IconData server = LucideIcons.server;
}
