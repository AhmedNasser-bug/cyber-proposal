// Cyber Proposal — Raw Figma Script (v2.1.0)
// Run in Figma via: Plugins -> Development -> Open Console (paste & Enter)
// OR paste into the "Scripter" Figma plugin and click Run.

(async () => {
  const FONT_DISPLAY = { family: "Inter", style: "Bold" };
  const FONT_BODY = { family: "Inter", style: "Regular" };
  await figma.loadFontAsync(FONT_DISPLAY);
  await figma.loadFontAsync(FONT_BODY);

  const hex = (h, a = 1) => {
    const c = h.replace("#", "");
    return {
      r: parseInt(c.slice(0, 2), 16) / 255,
      g: parseInt(c.slice(2, 4), 16) / 255,
      b: parseInt(c.slice(4, 6), 16) / 255,
      a,
    };
  };

  const C = {
    bg: hex("#090D16"),
    panel: hex("#0E121D", 0.95),
    scrim: hex("#04060E", 0.82),
    crtBg: hex("#050507"),
    cyan: hex("#22D3EE"),
    amber: hex("#F59E0B"),
    gold: hex("#FDE68A"),
    emerald: hex("#34D399"),
    violet: hex("#A78BFA"),
    rose: hex("#FB7185"),
    ember: hex("#FF551A"),
    crimson: hex("#FF2E63"),
    slate: hex("#334155"),
    text: hex("#F8FAFC"),
    muted: hex("#94A3B8"),
  };

  const page = figma.createPage();
  page.name = "Cyber Proposal — Menu UI (v2.1.0)";
  figma.currentPage = page;

  function makeRect(parent, x, y, w, h, fill, stroke = null, strokeW = 1) {
    const r = figma.createRectangle();
    r.x = x; r.y = y; r.resize(w, h);
    r.fills = fill ? [{ type: "SOLID", color: { r: fill.r, g: fill.g, b: fill.b }, opacity: fill.a ?? 1 }] : [];
    if (stroke) {
      r.strokes = [{ type: "SOLID", color: { r: stroke.r, g: stroke.g, b: stroke.b }, opacity: stroke.a ?? 1 }];
      r.strokeWeight = strokeW;
    }
    parent.appendChild(r);
    return r;
  }

  function makeText(parent, x, y, str, size = 14, color = C.text, bold = false, w = null) {
    const t = figma.createText();
    t.fontName = bold ? FONT_DISPLAY : FONT_BODY;
    t.fontSize = size;
    t.characters = str;
    t.fills = [{ type: "SOLID", color: { r: color.r, g: color.g, b: color.b }, opacity: color.a ?? 1 }];
    if (w) {
      t.textAutoResize = "HEIGHT";
      t.resize(w, t.height);
    }
    t.x = x; t.y = y;
    parent.appendChild(t);
    return t;
  }

  function makePanel(parent, x, y, w, h, accent = C.cyan, bg = C.panel) {
    const f = figma.createFrame();
    f.x = x; f.y = y; f.resize(w, h);
    f.fills = [{ type: "SOLID", color: { r: bg.r, g: bg.g, b: bg.b }, opacity: bg.a ?? 0.95 }];
    f.strokes = [{ type: "SOLID", color: { r: accent.r, g: accent.g, b: accent.b }, opacity: 1 }];
    f.strokeWeight = 1;
    // Left telemetry stripe
    makeRect(f, 0, 0, 5, h, accent);
    parent.appendChild(f);
    return f;
  }

  function makeButton(parent, x, y, w, h, label, accent = C.cyan, primary = false) {
    const f = figma.createFrame();
    f.x = x; f.y = y; f.resize(w, h);
    const bg = primary
      ? { r: accent.r * 0.28, g: accent.g * 0.28, b: accent.b * 0.28, a: 0.96 }
      : { r: 0.075, g: 0.1, b: 0.155, a: 0.96 };
    f.fills = [{ type: "SOLID", color: { r: bg.r, g: bg.g, b: bg.b }, opacity: bg.a }];
    f.strokes = [{ type: "SOLID", color: { r: accent.r, g: accent.g, b: accent.b }, opacity: 1 }];
    f.strokeWeight = 1.5;
    makeRect(f, 0, 0, primary ? 8 : 5, h, accent);
    makeText(f, 18, Math.round((h - 16) / 2), label, 14, primary ? C.gold : C.text, true);
    parent.appendChild(f);
    return f;
  }

  function makeArtboard(index, title, bg = C.bg) {
    const col = index % 3;
    const row = Math.floor(index / 3);
    const f = figma.createFrame();
    f.name = title;
    f.resize(1280, 720);
    f.x = col * 1360;
    f.y = row * 800;
    f.fills = [{ type: "SOLID", color: { r: bg.r, g: bg.g, b: bg.b }, opacity: 1 }];
    page.appendChild(f);
    return f;
  }

  // 01 // MAIN MENU
  {
    const ab = makeArtboard(0, "01 // Main Menu", hex("#1F2937"));
    makeText(ab, 620, 320, "SUNLIT CAIRO ILLUSTRATION\n(menu_sunlit_cairo.png)", 22, C.gold, true);
    const card = makePanel(ab, 44, 34, 480, 652, C.amber);
    makeRect(card, 26, 22, 92, 92, hex("#1E293B"), C.amber, 2);
    makeText(card, 50, 58, "LOGO", 14, C.amber, true);
    makeText(card, 132, 34, "CAIRO STREET // EL-SA3ADA", 12, C.cyan, true);
    makeText(card, 132, 54, "CYBER\nPROPOSAL", 30, C.text, true);
    makeText(card, 26, 130, "STREET RUN · CAFÉ ROGUELIKE · FAMILY VERDICT", 12, C.muted, false);
    makeText(card, 26, 152, "SALON VERDICTS // 0 OF 9 UNLOCKED", 12, C.gold, true);

    const btns = [
      ["01 // START PROPOSAL RUN", C.amber, true, 50],
      ["02 // COZY ENDLESS ARCADE · NO CLOCK", C.cyan, false, 44],
      ["03 // HOW TO PLAY", C.cyan, false, 40],
      ["04 // SETTINGS", C.violet, false, 40],
      ["05 // SALON VERDICTS (0 / 9)", C.amber, false, 40],
      ["06 // QUIT TO DESKTOP", C.rose, false, 38],
    ];
    let by = 290;
    for (const [lbl, col, pri, bh] of btns) {
      makeButton(card, 26, by, 428, bh, lbl, col, pri);
      by += bh + 10;
    }
    makeButton(card, 26, 602, 124, 28, "AUDIO: ON", C.cyan, false);
    makeButton(card, 158, 602, 144, 28, "FLASHES: ON", C.amber, false);
    makeText(card, 405, 608, "v2.1.0", 12, C.muted, true);
  }

  // 02 // PHONE CALL
  {
    const ab = makeArtboard(1, "02 // Phone Call");
    const ring = makePanel(ab, 410, 40, 460, 210, C.emerald);
    makeRect(ring, 26, 22, 80, 80, hex("#1E293B"), C.emerald, 2);
    makeText(ring, 122, 32, "● INCOMING CALL // CAIRO MOBILE", 12, C.emerald, true);
    makeText(ring, 122, 54, "FARAH", 28, C.gold, true);
    makeButton(ring, 26, 114, 408, 44, "01 // ANSWER CALL", C.emerald, true);
    makeButton(ring, 26, 166, 408, 34, "<< BACK TO MENU", C.slate, false);

    const choice = makePanel(ab, 280, 280, 720, 400, C.amber);
    makeText(choice, 120, 22, "SELECT PACE // \"WHEN ARE YOU GETTING HERE?\"", 20, C.gold, true);
    makeButton(choice, 28, 70, 664, 48, "TIER 01 // RELAXED — \"In a few hours\"  [07:00 · x1.0 EGP]", C.emerald, false);
    makeButton(choice, 28, 128, 664, 48, "TIER 02 // BALANCED — \"This afternoon\"  [04:30 · x1.5 EGP]", C.amber, true);
    makeButton(choice, 28, 186, 664, 48, "TIER 03 // TURBO RUSH — \"Leaving now!\"  [02:45 · x2.2 EGP]", C.rose, false);
    makeButton(choice, 28, 244, 664, 46, "FREEPLAY // COZY ENDLESS — \"Raincheck today\"  [NO CLOCK]", C.cyan, false);
    makeButton(choice, 28, 336, 664, 38, "<< BACK TO MENU", C.slate, false);
  }

  // 03 // SETTINGS MENU
  {
    const ab = makeArtboard(2, "03 // Settings Menu", C.scrim);
    const p = makePanel(ab, 230, 80, 820, 560, C.cyan);
    makeText(p, 24, 18, "SYSTEM SETTINGS", 22, C.gold, true);
    makeText(p, 600, 24, "AUTOSAVED // USER PROFILE", 12, C.cyan, true);
    const tabs = ["GRAPHICS", "AUDIO", "CONTROLS", "ACCESSIBILITY"];
    tabs.forEach((t, i) => makeButton(p, 24 + i * 192, 62, 184, 34, t, i === 0 ? C.cyan : C.slate, i === 0));
    const rows = [
      ["Display Mode", "Windowed / Borderless / Fullscreen", "Windowed"],
      ["Window Resolution", "Applies in Windowed mode", "1280 x 720"],
      ["VSync", "Reduce screen tearing", "ENABLED"],
      ["3D Directional Shadows", "Cast sun shadows on Cairo Street", "ENABLED"],
      ["ACES Glow & Bloom", "HDR bloom on lamps & CRT", "ENABLED"],
      ["Arcade CRT Curvature", "Scanlines & barrel warp", "ENABLED"],
      ["Screen Vignette", "Atmospheric dark-edge framing", "ENABLED"],
    ];
    rows.forEach(([title, sub, val], i) => {
      const rp = makePanel(p, 24, 112 + i * 52, 772, 46, C.slate);
      makeText(rp, 16, 6, title, 13, C.text, true);
      makeText(rp, 16, 24, sub, 11, C.muted, false);
      makeButton(rp, 570, 7, 186, 32, val, C.cyan, false);
    });
    makeButton(p, 24, 496, 210, 42, "RESET ALL DEFAULTS", C.rose, false);
    makeButton(p, 616, 496, 180, 42, "CLOSE [Esc]", C.cyan, true);
  }

  // 04 // HOW TO PLAY
  {
    const ab = makeArtboard(3, "04 // How To Play", C.scrim);
    const p = makePanel(ab, 220, 80, 840, 560, C.amber);
    makeText(p, 24, 18, "HOW TO PLAY // FIELD MANUAL", 22, C.gold, true);
    makeText(p, 640, 24, "CYBER PROPOSAL v2.1.0", 12, C.cyan, true);
    ["GAME LOOP", "3D OVERWORLD", "CAFE ARCADE", "SHOP & ENDINGS"].forEach((t, i) => {
      makeButton(p, 24 + i * 198, 62, 190, 34, t, i === 0 ? C.amber : C.slate, i === 0);
    });
    makePanel(p, 24, 114, 792, 115, C.amber);
    makeText(p, 42, 124, "01 // THE PROPOSAL RUN (3 STAGES)", 14, C.gold, true);
    makeText(p, 42, 148, "1. Phone Call: Pick pace.  2. Café Arcade: Shatter Crystal Towers & Cash Out.  3. Boutique & Salon: Buy outfit & face family.", 13, C.text, false, 750);
    makePanel(p, 24, 242, 792, 115, C.cyan);
    makeText(p, 42, 252, "02 // 4 DIFFICULTY MODES", 14, C.cyan, true);
    makeText(p, 42, 276, "Easy (7:00 x1.0) · Medium (4:30 x1.5) · Hard (2:45 x2.2) · Cozy (Endless, No Clock).", 13, C.text, false, 750);
    makePanel(p, 24, 370, 792, 110, C.rose);
    makeText(p, 42, 380, "03 // VOLUNTARY OVERTIME WARNING", 14, C.rose, true);
    makeText(p, 42, 404, "Past 00:00, gameplay continues in +LATE Overtime: FASHIONABLY LATE -> BABA IS FUMING -> STOOD THEM UP.", 13, C.text, false, 750);
    makeButton(p, 636, 496, 180, 42, "CLOSE [Esc]", C.amber, true);
  }

  // 05 // SALON VERDICTS GALLERY (3x3)
  {
    const ab = makeArtboard(4, "05 // Salon Verdicts Gallery", C.scrim);
    const p = makePanel(ab, 180, 70, 920, 580, C.amber);
    makeText(p, 24, 18, "SALON VERDICTS // 3 OF 9 UNLOCKED", 22, C.gold, true);
    makeText(p, 710, 24, "3x3 ORDER x MORAL MATRIX", 12, C.cyan, true);
    const cells = [
      ["LG", "THE GOLDEN GROOM", true], ["LN", "POLISHED & EARNEST", false], ["LE", "EMPTY-WALLET TAILORING", false],
      ["NG", "WARM & AUTHENTIC", true], ["NN", "THE HONEST EFFORT", true], ["NE", "HALF-BROKE & FLAKY", false],
      ["CG", "LEGEND IN FLIP-FLOPS", false], ["CN", "BOLDLY UNDERDRESSED", false], ["CE", "SALON CATASTROPHE", false],
    ];
    cells.forEach(([code, title, unlocked], i) => {
      const cx = 24 + (i % 3) * 294;
      const cy = 70 + Math.floor(i / 3) * 136;
      const cp = makePanel(p, cx, cy, 282, 124, unlocked ? C.amber : C.slate);
      makeText(cp, 14, 12, `[${code}]  ${unlocked ? "UNLOCKED ✓" : "LOCKED"}`, 11, unlocked ? C.emerald : C.muted, true);
      makeText(cp, 14, 34, unlocked ? title : "??? // UNDISCOVERED", 14, unlocked ? C.gold : C.muted, true, 254);
      makeText(cp, 14, 72, "Outfit + EGP% alignment criteria", 11, C.muted, false, 254);
    });
    makeButton(p, 24, 514, 210, 42, "RESET VERDICT ALBUM", C.rose, false);
    makeButton(p, 716, 514, 180, 42, "CLOSE [Esc]", C.amber, true);
  }

  // 06 // PAUSE MENU + SHARED HUD
  {
    const ab = makeArtboard(5, "06 // Pause Menu + Shared HUD");
    const hud = makePanel(ab, 14, 8, 1252, 46, C.amber);
    makeText(hud, 18, 14, "Proposal: 04:12      Total Won: 320 EGP      Clothes EGP: 180      Zone: Cairo Dusk", 14, C.gold, true);
    makeButton(hud, 1030, 9, 86, 28, "[?] HELP", C.amber, false);
    makeButton(hud, 1126, 9, 112, 28, "[Esc] PAUSE", C.cyan, false);

    const pm = makePanel(ab, 445, 96, 390, 540, C.cyan);
    makeText(pm, 148, 18, "PAUSED", 24, C.gold, true);
    makeText(pm, 58, 52, "MODE: MEDIUM · WALLET: 180 EGP · 04:12", 12, C.cyan, true);
    const pbtns = [
      ["01 // RESUME", C.cyan, true],
      ["02 // HOW TO PLAY", C.amber, false],
      ["03 // SETTINGS", C.cyan, false],
      ["04 // RESTART FULL RUN", C.amber, false],
      ["05 // MAIN MENU", C.cyan, false],
      ["06 // QUIT TO DESKTOP", C.rose, false],
      ["AUDIO: ON", C.slate, false],
    ];
    pbtns.forEach(([lbl, col, pri], i) => makeButton(pm, 24, 86 + i * 48, 342, 40, lbl, col, pri));
    makeText(pm, 24, 444, "WASD Move · Space Jump · Shift Dash · RMB Orbit · E Interact · Esc Pause", 11, C.muted, false, 342);
  }

  // 07 // CAFE ARCADE + DRAFT + WIPEOUT
  {
    const ab = makeArtboard(6, "07 // Café Arcade + Draft", C.crtBg);
    makeRect(ab, 40, 42, 1200, 644, C.crtBg, C.slate, 4);
    makeText(ab, 430, 12, "EL-SA3ADA ARCADE // CABINET CRT-04", 13, C.gold, true);
    makePanel(ab, 64, 58, 360, 62, C.slate);
    makeText(ab, 78, 68, "HP 100/100  SHD 40/40  |  W02 x1.25\nORBS [**....] 2/6 (+35)", 13, C.cyan, true);
    makePanel(ab, 856, 58, 360, 62, C.slate);
    makeText(ab, 870, 68, "POT: 185 EGP  |  WALLET: 210 EGP\nPROPOSAL  03:48", 13, C.gold, true);

    const draft = makePanel(ab, 144, 165, 992, 390, C.ember);
    makeText(draft, 24, 18, "WAVE 2 CLEARED // POT: 185 EGP", 20, C.gold, true);
    makeText(draft, 790, 20, "PICK IN 7.4s", 18, C.ember, true);
    [0, 1, 2].forEach((i) => {
      const card = makePanel(draft, 24 + i * 320, 80, 304, 210, i === 0 ? C.cyan : i === 1 ? C.ember : C.gold);
      makeText(card, 14, 12, `[${i + 1}]`, 13, C.text, true);
      makeText(card, 50, 96, `UPGRADE CARD ${i + 1}`, 15, C.text, true);
    });
    makeButton(draft, 24, 326, 468, 42, "[C] CASH OUT (+185 EGP)", C.amber, false);
    makeButton(draft, 504, 326, 464, 42, "[F] FORGE MERGE (-40 EGP)", C.crimson, false);

    const strip = makePanel(ab, 64, 638, 1152, 36, C.slate);
    makeText(strip, 14, 10, "[AUTO-AIM: ON]  WASD | SPC JMP | SHFT DSH | J/LMB | K/RMB | Q BMB", 12, C.text, true);
    makeButton(strip, 850, 5, 56, 26, "[?]", C.amber, false);
    makeButton(strip, 914, 5, 100, 26, "[Esc] PAUSE", C.cyan, false);
    makeButton(strip, 1022, 5, 120, 26, "[C] CASH OUT", C.amber, false);
  }

  // 08 // OUTFIT HUNT BOUTIQUE
  {
    const ab = makeArtboard(7, "08 // Outfit Hunt Boutique", hex("#291D18"));
    const hud = makePanel(ab, 14, 8, 1252, 46, C.amber);
    makeText(hud, 18, 14, "Proposal: 02:15      Clothes EGP: 310      Zone: El-Anaqa Boutique", 14, C.gold, true);
    makeText(ab, 230, 84, "EL-ANAQA BOUTIQUE · DOWNTOWN CAIRO", 18, C.gold, true);
    const rp = makePanel(ab, 886, 68, 380, 638, C.cyan);
    makeText(rp, 128, 30, "MATCH SILHOUETTES", 15, C.gold, true);
    makeText(rp, 128, 56, "Look: Formal (Lawful)", 13, C.cyan, false);
    for (let i = 0; i < 6; i++) {
      makeText(rp, 20, 140 + i * 38, i === 0 ? "Tailored Navy Suit     WORN ✓   [↩]" : `??? · Formal             ${90 + i * 15} EGP`, 12, i === 0 ? C.emerald : C.text, false);
    }
    makeButton(rp, 18, 536, 230, 38, "Sherlock Hint", C.amber, false);
    makeButton(rp, 256, 536, 106, 38, "<- Street", C.slate, false);
    makeButton(rp, 18, 582, 344, 44, "Checkout & Propose!", C.emerald, true);
  }

  // 09 // FAMILY SALON ENDING
  {
    const ab = makeArtboard(8, "09 // Family Salon Ending", hex("#32241C"));
    ["YOUSSEF", "BABA", "MAMA", "FARAH"].forEach((name, i) => {
      const card = makePanel(ab, 152 + i * 250, 136, 212, 248, C.amber);
      makeText(card, 74, 216, name, 13, C.gold, true);
    });
    const sum = makePanel(ab, 200, 440, 880, 224, C.amber);
    makeText(sum, 260, 20, "THE GOLDEN GROOM (Lawful Good)", 22, C.gold, true);
    makeText(sum, 90, 58, "Alignment: LAWFUL / GOOD (ON TIME) · Earned: 840 EGP · Best Wave: 4 · Bosses: 2", 13, C.text, false);
    makeText(sum, 180, 92, "Salon Verdict Album (3 / 9):  [LG ✓]  [ LN ]  [ LE ]  [NG ✓]  [NN ✓] ...", 12, C.cyan, false);
    makeButton(sum, 24, 148, 210, 44, "01 // NEW PROPOSAL RUN", C.cyan, true);
    makeButton(sum, 246, 148, 190, 44, "02 // MAIN MENU", C.amber, false);
    makeButton(sum, 448, 148, 210, 44, "03 // VERDICT ALBUM", C.violet, false);
    makeButton(sum, 670, 148, 186, 44, "04 // QUIT", C.rose, false);
  }

  figma.viewport.scrollAndZoomIntoView(page.children);
  figma.notify("Cyber Proposal: 9 Menu Artboards created!");
})();
