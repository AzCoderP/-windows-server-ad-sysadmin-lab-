const pptxgen = require("pptxgenjs");
const path = require("path");

const COLORS = {
  navy: "21295C",
  deepBlue: "065A82",
  teal: "1C7293",
  mint: "02C39A",
  ice: "CADCFC",
  white: "FFFFFF",
  offWhite: "F4F7FB",
  slate: "64748B",
  darkText: "1E293B",
  pass: "16A34A",
  warn: "D97706",
};

const pres = new pptxgen();
pres.layout = "LAYOUT_16x9";
pres.author = "Cavid";
pres.title = "System Administrator Final Layihə — b17son.local";
pres.subject = "Windows Server Domain Infrastructure";

function addHeaderBar(slide, title, step) {
  slide.addShape(pres.shapes.RECTANGLE, {
    x: 0,
    y: 0,
    w: 10,
    h: 0.85,
    fill: { color: COLORS.navy },
    line: { color: COLORS.navy },
  });
  slide.addText(title, {
    x: 0.5,
    y: 0.15,
    w: step ? 7.5 : 9,
    h: 0.55,
    fontFace: "Calibri",
    fontSize: 22,
    bold: true,
    color: COLORS.white,
    margin: 0,
  });
  if (step) {
    slide.addShape(pres.shapes.RECTANGLE, {
      x: 8.55,
      y: 0.18,
      w: 1.2,
      h: 0.5,
      fill: { color: COLORS.mint },
      line: { color: COLORS.mint },
    });
    slide.addText(step, {
      x: 8.55,
      y: 0.18,
      w: 1.2,
      h: 0.5,
      fontFace: "Calibri",
      fontSize: 12,
      bold: true,
      color: COLORS.navy,
      align: "center",
      valign: "middle",
      margin: 0,
    });
  }
}

function addBullets(slide, items, opts = {}) {
  const lines = items.map((item, i) => ({
    text: item,
    options: {
      bullet: true,
      breakLine: i < items.length - 1,
      fontSize: opts.fontSize || 14,
      color: opts.color || COLORS.darkText,
      fontFace: "Calibri",
    },
  }));
  slide.addText(lines, {
    x: opts.x || 0.55,
    y: opts.y || 1.1,
    w: opts.w || 4.3,
    h: opts.h || 4.2,
    valign: "top",
    margin: 0,
  });
}

function addCard(slide, x, y, w, h, title, body, accent) {
  slide.addShape(pres.shapes.RECTANGLE, {
    x,
    y,
    w,
    h,
    fill: { color: COLORS.white },
    line: { color: COLORS.ice, width: 1 },
    shadow: { type: "outer", color: "000000", blur: 4, offset: 1, angle: 135, opacity: 0.1 },
  });
  slide.addShape(pres.shapes.RECTANGLE, {
    x,
    y,
    w: 0.08,
    h,
    fill: { color: accent },
    line: { color: accent },
  });
  slide.addText(title, {
    x: x + 0.2,
    y: y + 0.15,
    w: w - 0.3,
    h: 0.35,
    fontFace: "Calibri",
    fontSize: 14,
    bold: true,
    color: COLORS.navy,
    margin: 0,
  });
  slide.addText(body, {
    x: x + 0.2,
    y: y + 0.55,
    w: w - 0.3,
    h: h - 0.7,
    fontFace: "Calibri",
    fontSize: 11,
    color: COLORS.slate,
    margin: 0,
  });
}

// Slide 1 — Title
{
  const slide = pres.addSlide();
  slide.background = { color: COLORS.navy };
  slide.addShape(pres.shapes.RECTANGLE, {
    x: 0,
    y: 4.6,
    w: 10,
    h: 1.025,
    fill: { color: COLORS.deepBlue },
    line: { color: COLORS.deepBlue },
  });
  slide.addText("System Administrator\nFinal Layihə", {
    x: 0.7,
    y: 1.2,
    w: 8.6,
    h: 1.8,
    fontFace: "Georgia",
    fontSize: 40,
    bold: true,
    color: COLORS.white,
    margin: 0,
  });
  slide.addText("Windows Server Domain Infrastructure — b17son.local", {
    x: 0.7,
    y: 3.0,
    w: 8.6,
    h: 0.6,
    fontFace: "Calibri",
    fontSize: 18,
    color: COLORS.ice,
    margin: 0,
  });
  slide.addText("Active Directory • DHCP • DNS • FSRM • Group Policy • File Server", {
    x: 0.7,
    y: 4.75,
    w: 8.6,
    h: 0.5,
    fontFace: "Calibri",
    fontSize: 13,
    color: COLORS.white,
    margin: 0,
  });
  slide.addText("Tələbə: Cavid  |  VMware Workstation Lab", {
    x: 0.7,
    y: 5.15,
    w: 8.6,
    h: 0.35,
    fontFace: "Calibri",
    fontSize: 11,
    italic: true,
    color: COLORS.ice,
    margin: 0,
  });
}

// Slide 2 — Məqsəd
{
  const slide = pres.addSlide();
  slide.background = { color: COLORS.offWhite };
  addHeaderBar(slide, "Layihənin Məqsədi");
  addCard(
    slide,
    0.55,
    1.15,
    4.1,
    2.0,
    "Real şirkət ssenarisi",
    "Mərkəzi idarə olunan domen infrastrukturu qurmaq. İstifadəçilər, kompüterlər və siyasətlər bir yerdən idarə olunur.",
    COLORS.teal
  );
  addCard(
    slide,
    5.35,
    1.15,
    4.1,
    2.0,
    "Öyrənilən texnologiyalar",
    "AD DS, DHCP, DNS, NTFS icazələri, SMB paylaşımı, FSRM file screen və Group Policy.",
    COLORS.mint
  );
  addBullets(
    slide,
    [
      "1 Domain Controller (Windows Server 2019 Core)",
      "2 client: HR1 və SMM1 (Windows 10/11 Pro)",
      "VMware NAT şəbəkəsində tam işlək lab mühiti",
      "Müəllimə canlı demo + avtomatik yoxlama skripti",
    ],
    { x: 0.55, y: 3.45, w: 8.9, h: 1.8 }
  );
}

// Slide 3 — Arxitektura
{
  const slide = pres.addSlide();
  slide.background = { color: COLORS.offWhite };
  addHeaderBar(slide, "Lab Arxitekturası", "VM");
  const boxes = [
    { x: 0.7, title: "DC1", sub: "Server 2019 Core\n192.168.10.10", color: COLORS.deepBlue },
    { x: 3.7, title: "HR1", sub: "Win 10/11 Pro\nDHCP client", color: COLORS.teal },
    { x: 6.7, title: "SMM1", sub: "Win 10/11 Pro\nDHCP client", color: COLORS.teal },
  ];
  boxes.forEach((b) => {
    slide.addShape(pres.shapes.RECTANGLE, {
      x: b.x,
      y: 1.5,
      w: 2.3,
      h: 2.2,
      fill: { color: COLORS.white },
      line: { color: b.color, width: 2 },
    });
    slide.addText(b.title, {
      x: b.x,
      y: 1.7,
      w: 2.3,
      h: 0.5,
      fontSize: 20,
      bold: true,
      color: b.color,
      align: "center",
      margin: 0,
    });
    slide.addText(b.sub, {
      x: b.x + 0.1,
      y: 2.35,
      w: 2.1,
      h: 1.0,
      fontSize: 11,
      color: COLORS.slate,
      align: "center",
      margin: 0,
    });
  });
  slide.addShape(pres.shapes.LINE, {
    x: 3.0,
    y: 2.6,
    w: 0.7,
    h: 0,
    line: { color: COLORS.mint, width: 2, endArrowType: "triangle" },
  });
  slide.addShape(pres.shapes.LINE, {
    x: 6.0,
    y: 2.6,
    w: 0.7,
    h: 0,
    line: { color: COLORS.mint, width: 2, endArrowType: "triangle" },
  });
  slide.addText("NAT Network — 192.168.10.0/24", {
    x: 0.7,
    y: 4.0,
    w: 8.6,
    h: 0.4,
    fontSize: 14,
    bold: true,
    color: COLORS.navy,
    align: "center",
    margin: 0,
  });
  addBullets(
    slide,
    [
      "VMware NAT DHCP söndürülür — server öz DHCP-sini verir",
      "Gateway: 192.168.10.1",
      "Client IP aralığı: 192.168.10.51 – 192.168.10.150",
    ],
    { x: 1.2, y: 4.45, w: 7.6, h: 1.0, fontSize: 12 }
  );
}

// Slide 4 — Parametrlər cədvəli
{
  const slide = pres.addSlide();
  slide.background = { color: COLORS.offWhite };
  addHeaderBar(slide, "Layihə Parametrləri", "Config");
  const rows = [
    [
      { text: "Parametr", options: { bold: true, fill: { color: COLORS.deepBlue }, color: COLORS.white } },
      { text: "Dəyər", options: { bold: true, fill: { color: COLORS.deepBlue }, color: COLORS.white } },
    ],
    ["Domain adı", "b17son.local"],
    ["Server IP", "192.168.10.10"],
    ["DHCP aralığı", "192.168.10.51 – 192.168.10.150"],
    ["Paylaşım", "\\\\DC1\\Shared (HR, SMM)"],
    ["OU-lar", "HR, SMM"],
    ["Qruplar", "HR_users, SMM_users"],
    ["İstifadəçilər", "HR, SMM"],
    ["GPO", "HR: CMD blok / SMM: CMD açıq"],
  ];
  slide.addTable(rows, {
    x: 0.55,
    y: 1.1,
    w: 8.9,
    h: 4.2,
    fontFace: "Calibri",
    fontSize: 12,
    color: COLORS.darkText,
    border: { pt: 0.5, color: COLORS.ice },
    fill: { color: COLORS.white },
    colW: [3.2, 5.7],
    rowH: 0.42,
    autoPage: false,
  });
}

// Slide 5 — Server Addım 1-2
{
  const slide = pres.addSlide();
  slide.background = { color: COLORS.offWhite };
  addHeaderBar(slide, "Server Qurulumu — DC və DHCP", "1-3");
  addCard(
    slide,
    0.55,
    1.1,
    2.85,
    3.8,
    "Addım 1: IP + Rename",
    "Statik IP: 192.168.10.10\nDNS: 127.0.0.1\nKompüter adı: DC1\nRestart",
    COLORS.deepBlue
  );
  addCard(
    slide,
    3.55,
    1.1,
    2.85,
    3.8,
    "Addım 2: Active Directory",
    "AD-Domain-Services + DNS\nInstall-ADDSForest\nDomain: b17son.local\nNetBIOS: B17SON",
    COLORS.teal
  );
  addCard(
    slide,
    6.55,
    1.1,
    2.85,
    3.8,
    "Addım 3: DHCP",
    "Scope: .51 – .150\nDNS: 192.168.10.10\nRouter: 192.168.10.1\nAdd-DhcpServerInDC",
    COLORS.mint
  );
  slide.addText("Skript: 01-Install-DomainController.ps1 → Run-All-ServerSetup.ps1", {
    x: 0.55,
    y: 5.05,
    w: 8.9,
    h: 0.35,
    fontSize: 11,
    italic: true,
    color: COLORS.slate,
    margin: 0,
  });
}

// Slide 6 — DNS + AD struktur
{
  const slide = pres.addSlide();
  slide.background = { color: COLORS.offWhite };
  addHeaderBar(slide, "DNS Bloklama və AD Strukturu", "4-5");
  addBullets(
    slide,
    [
      "youtube.com DNS zonası yaradılır",
      "A record → 0.0.0.0 (bloklama)",
      "Yoxlama: nslookup youtube.com",
      "OU=HR və OU=SMM yaradılır",
      "HR_users / SMM_users security groups",
      "HR və SMM istifadəçiləri yaradılır",
    ],
    { x: 0.55, y: 1.1, w: 4.5, h: 3.5 }
  );
  slide.addShape(pres.shapes.RECTANGLE, {
    x: 5.4,
    y: 1.2,
    w: 4.0,
    h: 3.5,
    fill: { color: COLORS.white },
    line: { color: COLORS.ice, width: 1 },
  });
  slide.addText("AD Strukturu", {
    x: 5.6,
    y: 1.35,
    w: 3.6,
    h: 0.35,
    fontSize: 14,
    bold: true,
    color: COLORS.navy,
    margin: 0,
  });
  slide.addText(
    "b17son.local\n├── OU=HR\n│   ├── User: HR\n│   ├── Group: HR_users\n│   └── Computer: HR1\n└── OU=SMM\n    ├── User: SMM\n    ├── Group: SMM_users\n    └── Computer: SMM1",
    {
      x: 5.6,
      y: 1.8,
      w: 3.6,
      h: 2.7,
      fontFace: "Consolas",
      fontSize: 11,
      color: COLORS.darkText,
      margin: 0,
    }
  );
}

// Slide 7 — File Share + FSRM
{
  const slide = pres.addSlide();
  slide.background = { color: COLORS.offWhite };
  addHeaderBar(slide, "Fayl Serveri və FSRM", "6-8");
  addCard(
    slide,
    0.55,
    1.1,
    4.3,
    2.2,
    "Shared Folder + NTFS",
    "C:\\Shared\\HR və C:\\Shared\\SMM\nSMB: \\\\DC1\\Shared\nHR yalnız HR qovluğuna\nSMM yalnız SMM qovluğuna",
    COLORS.deepBlue
  );
  addCard(
    slide,
    5.15,
    1.1,
    4.3,
    2.2,
    "FSRM File Screen",
    "Bloklanan: *.jpg, *.png, *.mp4\nHR və SMM qovluqlarında aktiv\nTest: fayl kopyalama → blok",
    COLORS.teal
  );
  slide.addTable(
    [
      [
        { text: "İstifadəçi", options: { bold: true, fill: { color: COLORS.ice } } },
        { text: "HR qovluğu", options: { bold: true, fill: { color: COLORS.ice } } },
        { text: "SMM qovluğu", options: { bold: true, fill: { color: COLORS.ice } } },
      ],
      ["HR", "✓ İcazə var", "✗ Access Denied"],
      ["SMM", "✗ Access Denied", "✓ İcazə var"],
    ],
    {
      x: 0.55,
      y: 3.55,
      w: 8.9,
      h: 1.5,
      fontSize: 12,
      border: { pt: 0.5, color: COLORS.ice },
      colW: [2.5, 3.2, 3.2],
    }
  );
}

// Slide 8 — Group Policy
{
  const slide = pres.addSlide();
  slide.background = { color: COLORS.offWhite };
  addHeaderBar(slide, "Group Policy (GPO)", "9");
  addCard(
    slide,
    0.55,
    1.2,
    4.2,
    3.5,
    "GPO_HR_Block_CommandPrompt",
    "OU=HR üçün link\nHKCU\\...\\System\nDisableCMD = 2\nHR1-də cmd bloklanır",
    COLORS.deepBlue
  );
  addCard(
    slide,
    5.25,
    1.2,
    4.2,
    3.5,
    "GPO_SMM_Allow_CommandPrompt",
    "OU=SMM üçün link\nDisableCMD = 0\nSMM1-də cmd açıqdır",
    COLORS.mint
  );
  slide.addText("Yoxlama: gpupdate /force → Win+R → cmd", {
    x: 0.55,
    y: 4.95,
    w: 8.9,
    h: 0.35,
    fontSize: 12,
    italic: true,
    color: COLORS.slate,
    margin: 0,
  });
}

// Slide 9 — Client setup
{
  const slide = pres.addSlide();
  slide.background = { color: COLORS.offWhite };
  addHeaderBar(slide, "Client Qurulumu — HR1 və SMM1", "10-11");
  addBullets(
    slide,
    [
      "Windows 10/11 Pro VM yarat (Home işləmir!)",
      "Network: NAT, DHCP ilə IP al",
      "Rename-Computer -NewName HR1 -Restart",
      "Add-Computer -DomainName b17son.local",
      "OUPath: OU=HR,DC=b17son,DC=local",
      "HR istifadəçisi ilə login",
      "Eyni addımlar SMM1 üçün (OU=SMM)",
    ],
    { x: 0.55, y: 1.1, w: 4.6, h: 4.0 }
  );
  slide.addShape(pres.shapes.RECTANGLE, {
    x: 5.5,
    y: 1.2,
    w: 3.95,
    h: 3.8,
    fill: { color: COLORS.navy },
    line: { color: COLORS.navy },
  });
  slide.addText(
    "$cred = Get-Credential\nAdd-Computer `\n  -DomainName \"b17son.local\" `\n  -Credential $cred `\n  -OUPath \"OU=HR,DC=b17son,DC=local\" `\n  -Force -Restart",
    {
      x: 5.7,
      y: 1.5,
      w: 3.55,
      h: 3.2,
      fontFace: "Consolas",
      fontSize: 11,
      color: COLORS.ice,
      margin: 0,
    }
  );
}

// Slide 10 — Yoxlama cədvəli
{
  const slide = pres.addSlide();
  slide.background = { color: COLORS.offWhite };
  addHeaderBar(slide, "Layihə Tələbləri — Yoxlama", "Demo");
  const reqRows = [
    [
      { text: "№", options: { bold: true, fill: { color: COLORS.deepBlue }, color: COLORS.white } },
      { text: "Tələb", options: { bold: true, fill: { color: COLORS.deepBlue }, color: COLORS.white } },
      { text: "Necə göstərmək", options: { bold: true, fill: { color: COLORS.deepBlue }, color: COLORS.white } },
    ],
    ["1", "Domain Controller", "Get-ADDomain"],
    ["2", "b17son.local", "DNSRoot yoxla"],
    ["3", "HR1 / SMM1", "Get-ADComputer"],
    ["4", "DHCP", "ipconfig /all (client)"],
    ["5", "YouTube blok", "nslookup youtube.com"],
    ["6", "Shared folder", "\\\\DC1\\Shared"],
    ["7", "Security Groups", "AD Users & Computers"],
    ["8", "OU HR / SMM", "AD strukturu"],
    ["9", "Folder permissions", "Cross-access test"],
    ["10", "FSRM", "jpg/mp4 kopyala"],
    ["11", "GPO CMD", "cmd aç / blok"],
  ];
  slide.addTable(reqRows, {
    x: 0.35,
    y: 0.95,
    w: 9.3,
    h: 4.5,
    fontSize: 9,
    border: { pt: 0.5, color: COLORS.ice },
    colW: [0.45, 2.5, 6.35],
    rowH: 0.34,
  });
  slide.addText("Avtomatik: .\\08-Verify-Project.ps1", {
    x: 0.55,
    y: 5.15,
    w: 8.9,
    h: 0.3,
    fontSize: 11,
    bold: true,
    color: COLORS.teal,
    margin: 0,
  });
}

// Slide 11 — Demo axını
{
  const slide = pres.addSlide();
  slide.background = { color: COLORS.offWhite };
  addHeaderBar(slide, "Müəllimə Canlı Demo Axını", "5 dəq");
  const steps = [
    ["1", "Server", "Get-ADDomain göstər"],
    ["2", "DHCP", "HR1-də ipconfig /all"],
    ["3", "DNS", "nslookup youtube.com → 0.0.0.0"],
    ["4", "Share", "HR → HR qovluğu OK, SMM denied"],
    ["5", "FSRM", "test.jpg kopyala → blok"],
    ["6", "GPO", "HR1 cmd blok, SMM1 cmd açıq"],
    ["7", "Script", "08-Verify-Project.ps1 → 11/11 PASS"],
  ];
  steps.forEach((s, i) => {
    const y = 1.15 + i * 0.62;
    slide.addShape(pres.shapes.OVAL, {
      x: 0.6,
      y: y + 0.02,
      w: 0.42,
      h: 0.42,
      fill: { color: COLORS.mint },
      line: { color: COLORS.mint },
    });
    slide.addText(s[0], {
      x: 0.6,
      y: y + 0.02,
      w: 0.42,
      h: 0.42,
      fontSize: 12,
      bold: true,
      color: COLORS.navy,
      align: "center",
      valign: "middle",
      margin: 0,
    });
    slide.addText(s[1], {
      x: 1.2,
      y: y,
      w: 1.5,
      h: 0.45,
      fontSize: 13,
      bold: true,
      color: COLORS.deepBlue,
      margin: 0,
    });
    slide.addText(s[2], {
      x: 2.8,
      y: y,
      w: 6.5,
      h: 0.45,
      fontSize: 12,
      color: COLORS.darkText,
      margin: 0,
    });
  });
}

// Slide 12 — Son
{
  const slide = pres.addSlide();
  slide.background = { color: COLORS.navy };
  slide.addText("Təşəkkürlər!", {
    x: 0.7,
    y: 1.8,
    w: 8.6,
    h: 1.0,
    fontFace: "Georgia",
    fontSize: 44,
    bold: true,
    color: COLORS.white,
    align: "center",
    margin: 0,
  });
  slide.addText("Suallar?", {
    x: 0.7,
    y: 3.0,
    w: 8.6,
    h: 0.6,
    fontSize: 24,
    color: COLORS.ice,
    align: "center",
    margin: 0,
  });
  slide.addText("Layihə qovluğu: C:\\Users\\cavid\\b16-sysadmin-project", {
    x: 0.7,
    y: 4.5,
    w: 8.6,
    h: 0.4,
    fontSize: 12,
    color: COLORS.mint,
    align: "center",
    margin: 0,
  });
}

const outPath = path.join(__dirname, "B17SON-Layihe-Teqdimat.pptx");
pres.writeFile({ fileName: outPath }).then(() => {
  console.log("Created:", outPath);
});