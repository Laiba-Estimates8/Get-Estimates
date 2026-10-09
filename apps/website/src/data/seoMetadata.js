export const SEO_SITE = {
  name: "Get Estimates",
  url: "https://getestimates.pk",
  email: "hello@getestimates.pk",
  locale: "en_PK",
  country: "Pakistan",
  address: {
    streetAddress: "124, Block L, Johar Town",
    addressLocality: "Lahore",
    addressRegion: "Punjab",
    addressCountry: "PK",
  },
  description:
    "Get Estimates helps homeowners in Pakistan plan home projects, calculate preliminary costs, compare design options, and connect with local fabricators for project bids.",
};

export const HOME_SEO = {
  path: "/",
  title: "Home Project Cost Estimates Pakistan | Get Estimates",
  heading: "Home project estimates in Pakistan, made clear",
  description:
    "Plan gates, doors, windows, wardrobes, ceilings and room projects with cost estimate tools, design inspiration and fabricator bids across Pakistan.",
  image: "/home-space-designer.jpg",
  type: "website",
  changefreq: "weekly",
  priority: "1.0",
  fallbackBodyHtml: `<main><article><h1>Home project estimates in Pakistan, made clear</h1><p>Plan gates, doors, windows, wardrobes, ceilings and room projects with preliminary cost tools, design inspiration and local fabricator bids across Pakistan.</p><p><a href="/inspiration-gallery/">Explore design inspiration</a> or <a href="/resources/home-project-planning-checklist/">prepare a clearer project brief</a>.</p></article></main>`,
};

export const STATIC_PAGE_SEO = {
  "/resources/home-project-planning-checklist/": {
    path: "/resources/home-project-planning-checklist/",
    title: "Home Project Planning Checklist Pakistan | Get Estimates",
    description:
      "Prepare measurements, site photos, materials, installation scope and quote-comparison questions with this free Pakistan home-project checklist.",
    image: "/home-space-designer.jpg",
    type: "article",
    changefreq: "monthly",
    priority: "0.85",
    fallbackBodyHtml: `<main><article><h1>Home Project Planning Checklist for Pakistan</h1><p>Prepare clearer measurements, site photos, material assumptions, installation scope and quotation questions before requesting a preliminary home-project estimate.</p><h2>Six planning steps</h2><ol><li>Define the exact project and required functions.</li><li>Capture width, height, depth and obstructions.</li><li>Photograph the site, access and installation area.</li><li>Record material, grade, thickness and finish assumptions.</li><li>Confirm transport, installation, taxes, timeline and warranty.</li><li>Compare like-for-like scope and request professional site verification.</li></ol><p>This educational checklist is not an engineering specification, contract, market-price index or final quotation.</p><p><a href="/inspiration-gallery/">Explore project inspiration</a> or <a href="/">visit Get Estimates</a>.</p></article></main>`,
  },
  "/blog/": {
    path: "/blog/",
    title: "Home Improvement Cost & Design Guides | Get Estimates",
    description:
      "Read practical Pakistan-focused guides for gates, wardrobes, ceilings, rooms, materials, measurements, project budgets and fabricator quotations.",
    image: "/home-furnishing.jpg",
    type: "blog",
    changefreq: "weekly",
    priority: "0.8",
  },
  "/inspiration-gallery/": {
    path: "/inspiration-gallery/",
    title: "Inspiration Gallery | Home Design Ideas Pakistan | Get Estimates",
    description:
      "Browse home design inspiration for gates, doors, windows, railings, safety grills, kitchen cabinets, wardrobes, ceilings, architecture and room designs in Pakistan.",
    image: "/home-space-designer.jpg",
    type: "website",
    changefreq: "daily",
    priority: "0.95",
  },
  "/faqs/": {
    path: "/faqs/",
    title: "Home Project Estimate FAQs | Get Estimates Pakistan",
    description:
      "Get answers about preliminary home project estimates, supported categories, measurements, fabricator bids, final quotations and using Get Estimates in Pakistan.",
    image: "/home-space-designer.jpg",
    type: "website",
    changefreq: "monthly",
    priority: "0.6",
  },
  "/privacy-policy/": {
    path: "/privacy-policy/",
    title: "Privacy Policy | Get Estimates",
    description:
      "Learn how Get Estimates collects, uses, protects and manages information submitted through its website, apps, estimate tools and contact forms.",
    image: "/home-space-designer.jpg",
    type: "website",
    changefreq: "yearly",
    priority: "0.3",
  },
  "/terms-conditions/": {
    path: "/terms-conditions/",
    title: "Terms and Conditions | Get Estimates",
    description:
      "Review the terms for using Get Estimates, preparing project estimates, browsing design inspiration, contacting fabricators and requesting support.",
    image: "/home-space-designer.jpg",
    type: "website",
    changefreq: "yearly",
    priority: "0.3",
  },
  "/account-deletion/": {
    path: "/account-deletion/",
    title: "Delete Your Account | Get Estimates",
    description:
      "Request deletion of a Get Estimates Homeowner, Designer or Fabricator account and review the deletion timeline and limited retention policy.",
    image: "/get-estimates-logo.png",
    type: "website",
    changefreq: "yearly",
    priority: "0.3",
  },
};

const galleryCategoryData = [
  {
    id: "doors_gate",
    label: "Doors & Gates",
    slug: "doors-gate",
    title: "Gate & Door Designs and Price Estimates | Get Estimates",
    image: "/home-doors-gate.jpg",
    subcategories: [
      ["main_gate", "Main Gate", "main-gate"],
      ["room_door", "Room Door", "room-door"],
      ["entrance_door", "Entrance Door", "entrance-door"],
    ],
  },
  {
    id: "windows",
    label: "Windows",
    slug: "windows",
    title: "Window Designs & Cost Estimates Pakistan | Get Estimates",
    image: "/home-windows.jpg",
    subcategories: [],
  },
  {
    id: "railings_and_grills",
    label: "Railings & Grills",
    slug: "railings-and-grills",
    title: "Railing & Safety Grill Estimates Pakistan | Get Estimates",
    image: "/home-railings-grills.jpg",
    subcategories: [
      ["railings", "Railings", "railings"],
      ["safety_grills", "Safety Grills", "safety-grills"],
    ],
  },
  {
    id: "wardrobe_panels",
    label: "Wardrobes & Panels",
    slug: "wardrobe-panels",
    title: "Wardrobe & Panel Cost Estimates Pakistan | Get Estimates",
    image: "/home-wardrobe-panels.jpg",
    subcategories: [
      ["kitchen_wardrobes", "Kitchen Wardrobes", "kitchen-wardrobes"],
      ["clothing_wardrobes", "Clothing Wardrobes", "clothing-wardrobes"],
      ["aluminium_panels", "Aluminium Panels", "aluminium-panels"],
    ],
  },
  {
    id: "space_designer",
    label: "Room & Space Design",
    slug: "space-designer",
    title: "Room Design Ideas & Project Estimates | Get Estimates",
    image: "/home-space-designer.jpg",
    subcategories: [
      ["kitchen", "Kitchen", "kitchen"],
      ["living_room", "Living Room", "living-room"],
      ["bedroom", "Bedroom", "bedroom"],
      ["home_office", "Home Office", "home-office"],
      ["bathroom", "Bathroom", "bathroom"],
      ["dining_room", "Dining Room", "dining-room"],
      ["study_room", "Study Room", "study-room"],
      ["restaurant", "Restaurant", "restaurant"],
      ["gaming_room", "Gaming Room", "gaming-room"],
      ["office", "Office", "office"],
      ["attic", "Attic", "attic"],
      ["toilet", "Toilet", "toilet"],
    ],
  },
  {
    id: "ceilings",
    label: "Ceilings",
    slug: "ceilings",
    title: "Ceiling Designs & Cost Estimates Pakistan | Get Estimates",
    image: "/home-ceilings.jpg",
    subcategories: [
      ["kitchen", "Kitchen Ceiling", "kitchen"],
      ["living_room", "Living Room Ceiling", "living-room"],
      ["bedroom", "Bedroom Ceiling", "bedroom"],
      ["home_office", "Home Office Ceiling", "home-office"],
      ["bathroom", "Bathroom Ceiling", "bathroom"],
      ["dining_room", "Dining Room Ceiling", "dining-room"],
      ["study_room", "Study Room Ceiling", "study-room"],
      ["restaurant", "Restaurant Ceiling", "restaurant"],
      ["gaming_room", "Gaming Room Ceiling", "gaming-room"],
      ["office", "Office Ceiling", "office"],
      ["attic", "Attic Ceiling", "attic"],
      ["toilet", "Toilet Ceiling", "toilet"],
    ],
  },
  {
    id: "architecture",
    label: "Architecture",
    slug: "architecture",
    title: "House Elevation & Layout Plans Pakistan | Get Estimates",
    image: "/home-architecture.jpg",
    subcategories: [],
  },
  {
    id: "furnishing",
    label: "Furnishing",
    slug: "furnishing",
    title: "Home Furnishing Ideas & Cost Estimates | Get Estimates",
    image: "/home-furnishing.jpg",
    subcategories: [],
  },
  {
    id: "marble_tiles",
    label: "Marble & Tiles",
    slug: "marble-tiles",
    title: "Marble & Tile Designs and Cost Estimates | Get Estimates",
    image: "/home-marble-tiles.jpg",
    subcategories: [],
  },
];

const availableSubcategoryImages = new Set([
  "aluminium-panels",
  "bathroom",
  "bedroom",
  "clothing-wardrobes",
  "entrance-door",
  "kitchen-wardrobes",
  "kitchen",
  "living-room",
  "main-gate",
  "railings",
  "room-door",
  "safety-grills",
]);

const ESTIMATE_ROUTE_CONTENT = {
  "/inspiration-gallery/doors-gate/": {
    title: "Gate & Door Prices in Pakistan | Cost Estimates",
    description:
      "Compare gate and door prices in Pakistan, including steel gates, wooden doors, installation, materials and measurements for clearer project estimates.",
    heading: "Gate and door prices and cost estimates in Pakistan",
    intro:
      "Compare main gates, entrance doors and room doors, then prepare the dimensions, material, finish and installation details needed for a clearer project estimate.",
    guideTitle: "What affects gate and door prices in Pakistan?",
    estimateFactors: [
      "Opening width, height, quantity and site measurements",
      "Steel, iron, wood, fibre, glass and mixed-material construction",
      "Sliding, swing, automatic, security and fire-rated requirements",
      "Hardware, finish, fabrication, delivery and installation city",
    ],
    relatedLinks: [
      ["Main gate price estimates", "/inspiration-gallery/doors-gate/main-gate/"],
      ["Entrance door price estimates", "/inspiration-gallery/doors-gate/entrance-door/"],
      ["Room door price estimates", "/inspiration-gallery/doors-gate/room-door/"],
    ],
  },
  "/inspiration-gallery/doors-gate/main-gate/": {
    primaryKeyword: "main gate price in Pakistan",
    targetKeywords: [
      "main gate price in Pakistan",
      "steel gate price in Pakistan",
      "automatic gate cost in Pakistan",
    ],
    lastmod: "2026-09-10",
    title: "Main Gate Price in Pakistan & Cost Estimate | Get Estimates",
    description:
      "Explore steel, iron, sliding and automatic main gate prices in Pakistan. Compare designs and prepare size, finish and installation details for an estimate.",
    heading: "Main gate prices and cost estimates in Pakistan",
    intro:
      "Explore steel, iron, sliding and automatic gate designs while preparing the opening size, finish, hardware and installation details needed for a practical quotation.",
    guideTitle: "Main gate estimate checklist",
    estimateFactors: [
      "Gate width, height and single- or double-leaf configuration",
      "Steel gauge, ironwork, sheet, wood finish or aluminium details",
      "Manual, sliding or automatic opening system and motor",
      "Paint, powder coating, transport, fabrication and installation",
    ],
    relatedLinks: [
      ["Entrance door estimates", "/inspiration-gallery/doors-gate/entrance-door/"],
      ["Railings and grills", "/inspiration-gallery/railings-and-grills/"],
    ],
    faqItems: [
      [
        "How is a main gate price calculated in Pakistan?",
        "Fabricators normally price a main gate from its measured width and height, steel or iron specification, sheet or decorative work, finish, hardware, opening system, transport and installation. A site measurement is needed before treating any online figure as a final quotation.",
      ],
      [
        "What details should I compare in main gate quotations?",
        "Compare the same gate dimensions, metal gauge, frame and sheet specification, hinges or rollers, lock, paint or powder coating, motor where required, transport, installation, warranty and tax treatment. A lower total may exclude important items.",
      ],
      [
        "Do sliding and automatic gates cost more than swing gates?",
        "They can cost more because tracks, rollers, motors, sensors, controls, electrical work and commissioning add to the fabrication scope. The available driveway space and gate weight also affect the suitable system.",
      ],
    ],
  },
  "/inspiration-gallery/doors-gate/entrance-door/": {
    title: "Entrance Door Price in Pakistan & Estimates | Get Estimates",
    description:
      "Compare wooden, steel, fibre and glass entrance door prices in Pakistan. Review designs and prepare material, size, hardware and installation details.",
    heading: "Entrance door prices and estimates in Pakistan",
    intro:
      "Compare wooden, steel, fibre and glass entrance doors, then record the opening size, frame, lock, finish and installation requirements for a clearer estimate.",
    guideTitle: "Entrance door cost factors",
    estimateFactors: [
      "Door and frame dimensions, thickness and opening direction",
      "Wood species, steel, fibre, glass and decorative panels",
      "Lockset, handles, hinges, security and weather protection",
      "Polish or paint finish, delivery and installation",
    ],
    relatedLinks: [
      ["Main gate estimates", "/inspiration-gallery/doors-gate/main-gate/"],
      ["Room door estimates", "/inspiration-gallery/doors-gate/room-door/"],
    ],
  },
  "/inspiration-gallery/doors-gate/room-door/": {
    primaryKeyword: "room door price in Pakistan",
    targetKeywords: [
      "room door price in Pakistan",
      "wooden room door price in Pakistan",
      "fibre door price in Pakistan",
    ],
    lastmod: "2026-09-10",
    title: "Room Door Price in Pakistan & Cost Estimate | Get Estimates",
    description:
      "Compare wooden, fibre, steel and sliding room door prices in Pakistan. Prepare quantity, size, frame, hardware, finish and installation details for an estimate.",
    heading: "Room door prices and cost estimates in Pakistan",
    intro:
      "Explore room door designs and compare wooden, fibre, steel and sliding options before preparing quantity, measurements, frames, hardware and finish details.",
    guideTitle: "Room door estimate checklist",
    estimateFactors: [
      "Number of doors plus leaf and frame dimensions",
      "Solid wood, engineered wood, fibre, steel or glass construction",
      "Frames, locks, handles, hinges and sliding hardware",
      "Polish, paint, delivery, fitting and installation",
    ],
    relatedLinks: [
      ["Entrance door estimates", "/inspiration-gallery/doors-gate/entrance-door/"],
      ["Wardrobe estimates", "/inspiration-gallery/wardrobe-panels/"],
    ],
    faqItems: [
      [
        "What affects room door prices in Pakistan?",
        "The main factors are door quantity, leaf and frame dimensions, solid wood or engineered material, surface finish, lockset, hinges, handles, delivery and fitting. Custom sizes, premium hardware and detailed carving usually increase the quotation.",
      ],
      [
        "Should a room door quotation include the frame and hardware?",
        "Ask the fabricator to state this clearly. Some quotations cover only the shutter, while others include the frame, architrave, hinges, lock, handles, polish or paint and installation. Compare the same scope before choosing a price.",
      ],
      [
        "How do I prepare measurements for a room door estimate?",
        "Record the opening width and height, wall thickness, opening direction and number of doors. Note whether an old frame must be removed and add clear photos. The fabricator should verify final site dimensions before production.",
      ],
    ],
  },
  "/inspiration-gallery/windows/": {
    primaryKeyword: "aluminium window price in Pakistan",
    targetKeywords: [
      "aluminium window price in Pakistan",
      "UPVC window price in Pakistan",
      "window price per square foot Pakistan",
    ],
    lastmod: "2026-09-10",
    title: "UPVC & Aluminium Window Prices Pakistan | Get Estimates",
    description:
      "Compare UPVC, aluminium, glass and sliding window prices in Pakistan. Prepare dimensions, glass, hardware and installation details for a cost estimate.",
    heading: "UPVC and aluminium window prices in Pakistan",
    intro:
      "Compare UPVC, aluminium, glass and sliding window options, then prepare opening dimensions, frame profile, glass, hardware and installation details for an estimate.",
    guideTitle: "What affects window cost?",
    estimateFactors: [
      "Opening width, height, quantity and window configuration",
      "UPVC or aluminium profile series, colour and reinforcement",
      "Single, double, tempered, laminated or tinted glass",
      "Mesh, locks, handles, delivery, removal and installation",
    ],
    relatedLinks: [
      ["Safety grill estimates", "/inspiration-gallery/railings-and-grills/safety-grills/"],
      ["Room design projects", "/inspiration-gallery/space-designer/"],
    ],
    faqItems: [
      [
        "How are aluminium and UPVC window prices calculated?",
        "Window estimates start with measured frame area and configuration, then account for the aluminium or UPVC profile, reinforcement, glass specification, mesh, locks, handles, removal, delivery and installation. Rates are not comparable unless these specifications match.",
      ],
      [
        "Does window price per square foot include glass and installation?",
        "Not always. Ask whether the quoted unit rate includes the selected glass thickness and type, frame profile, hardware, mesh, sealants, transport, removal of existing windows and fitting. Request exclusions in writing.",
      ],
      [
        "What should I measure before requesting a window estimate?",
        "Measure each opening's width and height, count the required windows and note fixed, sliding or casement operation. Record wall condition, floor access, colour, glazing, ventilation and security requirements for site verification.",
      ],
    ],
  },
  "/inspiration-gallery/wardrobe-panels/": {
    primaryKeyword: "wardrobe cost in Pakistan",
    targetKeywords: [
      "wardrobe cost in Pakistan",
      "built in wardrobe price in Pakistan",
      "sliding wardrobe cost in Pakistan",
    ],
    lastmod: "2026-09-10",
    title: "Wardrobe Cost in Pakistan: Built-in & Sliding | Get Estimates",
    description:
      "Compare built-in, sliding and walk-in wardrobe costs in Pakistan. Prepare dimensions, board, finish, storage, hardware and installation details for a quotation.",
    heading: "Built-in, sliding and walk-in wardrobe costs in Pakistan",
    intro:
      "Compare wardrobe and panel designs, then prepare wall dimensions, internal storage, board, finish, hardware and installation requirements for a clearer quotation.",
    guideTitle: "Wardrobe estimate checklist",
    estimateFactors: [
      "Wall width, height, depth and number of wardrobe sections",
      "MDF, particle board, plywood, laminate, acrylic or veneer finish",
      "Sliding or hinged shutters, drawers, hanging and accessories",
      "Hardware brand, lighting, delivery and installation",
    ],
    relatedLinks: [
      ["Clothing wardrobe estimates", "/inspiration-gallery/wardrobe-panels/clothing-wardrobes/"],
      ["Kitchen wardrobe ideas", "/inspiration-gallery/wardrobe-panels/kitchen-wardrobes/"],
    ],
    faqItems: [
      [
        "How is wardrobe cost calculated in Pakistan?",
        "Wardrobe cost depends on measured width, height and depth, internal sections, board and backing specification, laminate or veneer finish, shutter style, drawers, hanging accessories, hardware, lighting, delivery and installation.",
      ],
      [
        "Are sliding wardrobes more expensive than hinged wardrobes?",
        "They may be when the design uses premium tracks, large shutters, mirrors, soft-close hardware or extra structural support. Hinged designs can also become more expensive with detailed fronts, many drawers or premium hinges, so compare complete specifications.",
      ],
      [
        "What should a wardrobe quotation include?",
        "Ask for board type and thickness, back panel, edge treatment, finish, internal layout, shutters, handles, tracks or hinges, drawer channels, accessories, lighting, transport, installation, taxes and warranty. Confirm the final site measurement before fabrication.",
      ],
    ],
  },
  "/inspiration-gallery/ceilings/": {
    primaryKeyword: "false ceiling cost per sq ft in Pakistan",
    targetKeywords: [
      "false ceiling cost per sq ft in Pakistan",
      "gypsum ceiling price in Pakistan",
      "POP ceiling cost in Pakistan",
    ],
    lastmod: "2026-09-10",
    title: "False Ceiling Cost per Sq Ft Pakistan | Get Estimates",
    description:
      "Compare false ceiling costs per square foot in Pakistan for gypsum, POP, wood and aluminium. Prepare area, design, lighting and installation details.",
    heading: "False ceiling cost per square foot in Pakistan",
    intro:
      "Explore gypsum, POP, wooden and aluminium ceiling designs, then prepare room area, levels, lighting and finishing details for a practical cost estimate.",
    guideTitle: "False ceiling cost factors",
    estimateFactors: [
      "Room length, width, ceiling height and total covered area",
      "Gypsum, POP, wood, aluminium or mixed-material system",
      "Single or multi-level design, curves, coves and cut-outs",
      "Lighting, electrical work, paint, access and installation city",
    ],
    relatedLinks: [
      ["Living room ceiling ideas", "/inspiration-gallery/ceilings/living-room/"],
      ["Bedroom ceiling ideas", "/inspiration-gallery/ceilings/bedroom/"],
    ],
    faqItems: [
      [
        "How is false ceiling cost per square foot calculated in Pakistan?",
        "Start with the measured covered area, then specify gypsum, POP, wood, aluminium or a mixed system. Framing, levels, curves, coves, cut-outs, lighting, electrical work, paint, access, wastage and installation location affect the final quotation.",
      ],
      [
        "Does a false ceiling square-foot rate include lights and paint?",
        "Not necessarily. Some rates cover only framing and boards or POP work. Ask whether wiring, fixtures, LED strips, cut-outs, coves, primer, paint, scaffolding, transport and finishing are included before comparing totals.",
      ],
      [
        "How do I measure a room for a false ceiling estimate?",
        "Record room length and width to calculate the base area, plus ceiling height and the size of any excluded sections. Mark planned levels, borders, coves, curves, fans, lights, access panels and existing services for professional site verification.",
      ],
    ],
  },
  "/inspiration-gallery/space-designer/": {
    title: "Room Renovation Cost Estimate Pakistan | Get Estimates",
    description:
      "Plan bedroom, living room and interior renovation costs in Pakistan. Compare designs and prepare dimensions, finishes, furniture and installation details.",
    heading: "Room renovation cost estimates in Pakistan",
    intro:
      "Plan living room, bedroom and interior projects by collecting room dimensions, design direction, finishes, furniture and installation requirements before requesting quotations.",
    guideTitle: "Room renovation estimate checklist",
    estimateFactors: [
      "Room dimensions, existing condition and demolition requirements",
      "Floor, wall, ceiling, lighting, joinery and furniture scope",
      "Material grade, finish quality and custom fabrication",
      "Labour, delivery, installation, city and project timeline",
    ],
    relatedLinks: [
      ["Living room projects", "/inspiration-gallery/space-designer/living-room/"],
      ["Bedroom projects", "/inspiration-gallery/space-designer/bedroom/"],
      ["Ceiling estimates", "/inspiration-gallery/ceilings/"],
    ],
  },
};

function withEstimateRouteContent(entry) {
  return {
    ...entry,
    ...(ESTIMATE_ROUTE_CONTENT[entry.path] ?? {}),
  };
}

function galleryDescription(label) {
  return `Explore ${label.toLowerCase()} designs for Pakistani homes, compare styles and materials, and prepare project details for clearer estimates from local fabricators.`;
}

function subcategoryTitle(label, categoryId) {
  if (categoryId === "ceilings") {
    return `${label} Designs & Cost Estimates | Get Estimates`;
  }
  if (categoryId === "wardrobe_panels") {
    return `${label} Cost Estimates Pakistan | Get Estimates`;
  }
  return `${label} Designs & Cost Estimates Pakistan | Get Estimates`;
}

export const GALLERY_ROUTE_SEO = galleryCategoryData.flatMap((category) => {
  const categoryPath = `/inspiration-gallery/${category.slug}/`;
  const categoryEntry = {
    categoryId: category.id,
    subcategoryId: "",
    label: category.label,
    path: categoryPath,
    title: category.title,
    description: galleryDescription(category.label),
    image: category.image,
    type: "website",
    changefreq: "weekly",
    priority: "0.75",
  };

  const subcategoryEntries = category.subcategories.map(([id, label, slug]) => ({
    categoryId: category.id,
    subcategoryId: id,
    label,
    parentLabel: category.label,
    path: `${categoryPath}${slug}/`,
    title: subcategoryTitle(label, category.id),
    description: galleryDescription(label),
    image: availableSubcategoryImages.has(slug)
      ? `/subcategories/${slug}.jpg`
      : category.image,
    type: "website",
    changefreq: "weekly",
    priority: "0.7",
  }));

  return [categoryEntry, ...subcategoryEntries].map(withEstimateRouteContent);
});

export const INDEXABLE_PAGE_SEO = [
  HOME_SEO,
  ...Object.values(STATIC_PAGE_SEO),
  ...GALLERY_ROUTE_SEO,
];

export function getStaticPageSeo(path = "/") {
  const normalized = path === "/" ? "/" : `${path.replace(/\/+$/, "")}/`;
  if (normalized === "/") return HOME_SEO;
  return STATIC_PAGE_SEO[normalized] ?? null;
}

export function getGalleryRouteSeo(categoryId = "", subcategoryId = "") {
  return GALLERY_ROUTE_SEO.find(
    (entry) => entry.categoryId === categoryId && entry.subcategoryId === subcategoryId,
  ) ?? STATIC_PAGE_SEO["/inspiration-gallery/"];
}
