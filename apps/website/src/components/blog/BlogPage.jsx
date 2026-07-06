import { useEffect, useMemo, useState } from "react";
import { FOOTER } from "../../data/furnitureDemo";
import {
  getBlogStructuredData,
  getBreadcrumbStructuredData,
  getWebPageStructuredData,
  setSeo,
} from "../../lib/seo";
import { fetchPublishedBlogPosts } from "../../lib/blogPostsApi";
import { EstimatesNav } from "../estimates/EstimatesNav";

const FEATURED_STORY = {
  id: "featured-calm-living-room",
  badge: "Editor's pick",
  image: "/home-furnishing.jpg",
  tag: "Living room",
  title: "How to build a calm, elevated living room with just a few thoughtful pieces",
  excerpt:
    "A practical guide to layering scale, texture, and storage so the room feels intentional without losing the relaxed, livable energy of home.",
  meta: "6 min read",
  body: [
    "A living room feels elevated when every piece earns its place. Start with one clear anchor such as a sofa that suits the scale of the room, then build around it with one or two shapes that soften the silhouette, like a rounded coffee table or a curved accent chair.",
    "Texture is often what makes the room feel finished instead of staged. Mix woven upholstery, matte wood, soft rugs, and a small amount of stone or glass so the eye keeps moving without the palette becoming busy.",
    "Storage should disappear into the design. Closed cabinetry, slim shelving, and baskets help the room stay calm while still supporting everyday use. When the practical elements look intentional, the whole room feels more expensive and more livable at the same time.",
  ],
};

const STORIES = [
  {
    id: "sofa-styling-checklist",
    topic: "Living room",
    image: "/home-furnishing.jpg",
    tag: "Living room",
    title: "The sofa styling checklist that makes a room feel complete",
    excerpt:
      "Use scale, textiles, and lighting together so the centerpiece of the home feels finished from every angle.",
    meta: "5 min read",
    featured: true,
    body: [
      "The sofa is usually the visual anchor of the room, so the styling around it needs to support its scale instead of competing with it. Begin with a rug large enough to ground the seating area, then choose a coffee table that leaves enough breathing room for movement while still feeling connected to the sofa.",
      "Pillows and throws work best when they bring contrast in texture rather than too many colors. A mix of boucle, linen, and soft woven patterns can make a neutral sofa feel layered without becoming busy.",
      "Lighting completes the composition. Add a floor lamp or table lamp near one end of the sofa so the room feels usable in the evening, and make sure nearby side tables are proportionate to both the arm height and the surrounding seating.",
    ],
  },
  {
    id: "bedroom-feel-expensive",
    topic: "Bedroom",
    image: "/home-wardrobe-panels.jpg",
    tag: "Bedroom",
    title: "How to make a bedroom feel expensive without overfilling it",
    excerpt: "Pick a quiet palette, keep the furniture low and balanced, and let the textiles do the softening.",
    meta: "4 min read",
    body: [
      "A more expensive-feeling bedroom usually starts with restraint. Keep the palette calm, repeat a few tones across the bed, curtains, and accent pieces, and avoid introducing too many small decorative objects at once.",
      "Furniture should feel balanced from wall to wall. Matching nightstands are not always necessary, but similar visual weight on each side of the bed helps the room feel composed and intentional.",
      "Soft goods do the heavy lifting. Layer a duvet, coverlet, pillows, and a textured throw so the bed looks full and inviting. When the textiles feel rich, the whole room feels more finished even with fewer pieces.",
    ],
  },
  {
    id: "dining-lighting-rules",
    topic: "Dining room",
    image: "/home-space-designer.jpg",
    tag: "Dining room",
    title: "Dining room lighting rules that instantly make the space feel polished",
    excerpt: "A few practical spacing rules can make even a simple table setup look styled and welcoming.",
    meta: "3 min read",
    body: [
      "Dining rooms look polished when the light fixture feels properly scaled to the table. Aim for a fixture that visually fills the center of the table without overwhelming the chairs or sight lines around it.",
      "Height matters as much as size. A pendant that hangs too high loses intimacy, while one that hangs too low interrupts conversation. Keeping the fixture low enough to create atmosphere but high enough to preserve visibility usually gives the best result.",
      "Support the main light with softer secondary sources if the room feels flat. A nearby sconce, buffet lamp, or candlelight layer can make the dining space feel warmer and more complete in the evening.",
    ],
  },
  {
    id: "small-home-office-focus",
    topic: "Office",
    image: "/home-wardrobe-panels.jpg",
    tag: "Office",
    title: "Designing a small home office that stays focused and comfortable",
    excerpt: "Choose a desk, chair, and storage rhythm that keeps the room productive but still relaxed.",
    meta: "4 min read",
    body: [
      "Small home offices work best when the furniture supports one clear workflow. Start with a desk size that fits the essential tasks you do most often, then choose a chair that feels comfortable enough for long sessions without visually overpowering the room.",
      "Storage should be close but calm. Open shelves can be beautiful, but they need editing. If the room starts to feel visually noisy, mix in drawers or closed cabinets so the backdrop stays settled.",
      "Lighting and tone matter more than people expect. Natural light is ideal, but a focused task lamp and a warmer ambient source can make the office feel less sterile and easier to stay in throughout the day.",
    ],
  },
  {
    id: "outdoor-furniture-real-life",
    topic: "Outdoor",
    image: "/home-railings-grills.jpg",
    tag: "Outdoor",
    title: "Outdoor furniture that can handle real life and still look refined",
    excerpt: "The best outdoor setups balance durability, maintenance, and a softer residential feel.",
    meta: "5 min read",
    body: [
      "Outdoor furniture needs to survive weather, but it should still feel connected to the style of the home. Look for silhouettes and finishes that echo the interior so the transition between spaces feels intentional.",
      "Materials matter most where wear is unavoidable. Powder-coated metal, performance fabric, and easy-care woods or composites can keep the setup looking strong without constant maintenance.",
      "A refined outdoor space also needs softness. Layer in cushions, planters, lanterns, and a rug where practical so the area feels like a room rather than a row of durable pieces placed outside.",
    ],
  },
  {
    id: "entryway-storage-light-focal",
    topic: "Entryway",
    image: "/home-doors-gate.jpg",
    tag: "Entryway",
    title: "A calmer entryway starts with storage, light, and one strong focal point",
    excerpt: "A console, a mirror, and the right accents can make the whole home feel more organized.",
    meta: "3 min read",
    body: [
      "The entryway sets the emotional tone of the home, so it should feel clear and intentional from the first glance. Begin with one practical piece such as a console or storage bench that handles keys, bags, or shoes without taking up too much depth.",
      "Light helps the space feel welcoming. If natural light is limited, add a lamp or sconce so the area still has warmth in the morning and evening.",
      "Finish with one focal point, like a mirror, artwork, or sculptural vase. The goal is not to decorate every surface, but to make the entry feel considered and easy to maintain.",
    ],
  },
];

const EDITORIAL_TOPICS = ["Living rooms", "Bedrooms", "Lighting", "Storage", "Outdoor", "Entryways"];

export function BlogPage() {
  const [searchQuery, setSearchQuery] = useState("");
  const [activeStory, setActiveStory] = useState(null);
  const [commentsByStory, setCommentsByStory] = useState({});
  const [commentForm, setCommentForm] = useState({ name: "", email: "", comment: "" });
  const [remotePosts, setRemotePosts] = useState([]);
  const [blogLoading, setBlogLoading] = useState(true);
  const [blogError, setBlogError] = useState("");

  const { hasRemotePosts, featuredStory, stories, allStories } = useMemo(() => {
    const hasPosts = remotePosts.length > 0;
    const featured = (hasPosts && (remotePosts.find((post) => post.featured) || remotePosts[0])) || FEATURED_STORY;
    const list = hasPosts
      ? (remotePosts.length === 1 ? remotePosts : remotePosts.filter((post) => post.id !== featured.id))
      : STORIES;
    return {
      hasRemotePosts: hasPosts,
      featuredStory: featured,
      stories: list,
      allStories: [featured, ...list].filter(
        (post, index, collection) => collection.findIndex((entry) => entry.id === post.id) === index,
      ),
    };
  }, [remotePosts]);

  useEffect(() => {
    setSeo({
      title: "Interior Design Blog | Furniture Styling Tips | Get Estimates",
      description:
        "Read practical furniture styling tips, room design ideas, lighting rules, storage advice, and home inspiration from Get Estimates.",
      path: "/blog",
      image: "/home-furnishing.jpg",
      type: "blog",
      keywords: [
        "interior design blog",
        "furniture styling tips",
        "home inspiration",
        "living room ideas",
        "bedroom design",
        "home office design",
      ],
      structuredData: [
        getBreadcrumbStructuredData([
          { name: "Home", path: "/" },
          { name: "Blog", path: "/blog" },
        ]),
        getWebPageStructuredData({
          title: "Interior Design Blog | Furniture Styling Tips | Get Estimates",
          description:
            "Read practical furniture styling tips, room design ideas, lighting rules, storage advice, and home inspiration from Get Estimates.",
          path: "/blog",
          image: "/home-furnishing.jpg",
          type: "Blog",
        }),
        getBlogStructuredData({ posts: allStories }),
      ],
    });
    window.scrollTo(0, 0);
  }, [allStories]);

  useEffect(() => {
    let alive = true;
    fetchPublishedBlogPosts()
      .then((result) => {
        if (!alive) return;
        setRemotePosts(result.posts || []);
        setBlogError(result.error || "");
      })
      .catch((error) => {
        if (!alive) return;
        setBlogError(String(error?.message || error || "Could not load published blog posts."));
      })
      .finally(() => {
        if (!alive) return;
        setBlogLoading(false);
      });
    return () => {
      alive = false;
    };
  }, []);

  useEffect(() => {
    if (!activeStory) return undefined;

    const previousOverflow = document.body.style.overflow;
    document.body.style.overflow = "hidden";

    const onKeyDown = (event) => {
      if (event.key === "Escape") {
        setActiveStory(null);
      }
    };

    window.addEventListener("keydown", onKeyDown);
    return () => {
      document.body.style.overflow = previousOverflow;
      window.removeEventListener("keydown", onKeyDown);
    };
  }, [activeStory]);

  const normalizedQuery = searchQuery.trim().toLowerCase();
  const visibleStories = stories.filter((story) => {
    if (!normalizedQuery) {
      return true;
    }

    return [story.title, story.topic, story.tag, story.excerpt].some((value) =>
      String(value ?? "").toLowerCase().includes(normalizedQuery),
    );
  });

  const openStoryModal = (story) => {
    setActiveStory(story);
    setCommentForm({ name: "", email: "", comment: "" });
  };

  const closeStoryModal = () => {
    setActiveStory(null);
  };

  const handleCommentFieldChange = (event) => {
    const { name, value } = event.target;
    setCommentForm((current) => ({ ...current, [name]: value }));
  };

  const handleCommentSubmit = (event) => {
    event.preventDefault();
    if (!activeStory) return;

    const payload = {
      name: commentForm.name.trim(),
      email: commentForm.email.trim(),
      comment: commentForm.comment.trim(),
      submittedAt: new Date().toLocaleDateString(),
    };

    if (!payload.name || !payload.email || !payload.comment) return;

    setCommentsByStory((current) => ({
      ...current,
      [activeStory.id]: [...(current[activeStory.id] || []), payload],
    }));

    setCommentForm({ name: "", email: "", comment: "" });
  };

  const activeStoryComments = activeStory ? commentsByStory[activeStory.id] || [] : [];

  return (
    <div className="estimates-page blog-page">
      <EstimatesNav currentPath="/blog" />

      <main className="blog-page__main">
        <section className="blog-page__subheader" aria-label="Blog search">
          <div className="blog-page__subheader-inner">
            <div className="blog-page__subheader-copy">
              <p className="blog-page__subheader-kicker">Get Estimates Journal</p>
              <p className="blog-page__subheader-text">Luxury room ideas, styling decisions, and estimate-ready home planning notes.</p>
            </div>
            <label className="blog-page__searchbar" aria-label="Search blog stories">
              <svg viewBox="0 0 24 24" aria-hidden="true">
                <path
                  d="M10.5 4a6.5 6.5 0 1 0 4.06 11.58l4.43 4.43 1.41-1.41-4.43-4.43A6.5 6.5 0 0 0 10.5 4Zm0 2a4.5 4.5 0 1 1 0 9 4.5 4.5 0 0 1 0-9Z"
                  fill="currentColor"
                />
              </svg>
              <input
                type="search"
                value={searchQuery}
                onChange={(event) => setSearchQuery(event.target.value)}
                placeholder="Search blog text and cost estimation"
              />
            </label>
          </div>
        </section>

        <section className="blog-page__banner" id="featured">
          <div className="blog-page__banner-inner">
            <div className="blog-page__banner-copy">
              <p className="blog-page__banner-kicker">{featuredStory.badge || featuredStory.tag || "Featured story"}</p>
              <h1 className="blog-page__banner-title">{featuredStory.title}</h1>
              <p className="blog-page__banner-text">{featuredStory.excerpt}</p>
              <div className="blog-page__banner-actions">
                <a href="#stories" className="blog-page__cta blog-page__cta--solid">
                  Browse stories
                </a>
                <a href="#contact" className="blog-page__cta blog-page__cta--ghost">
                  Contact sales
                </a>
              </div>
              <div className="blog-page__topic-strip" aria-label="Featured blog topics">
                {EDITORIAL_TOPICS.map((topic) => (
                  <span key={topic}>{topic}</span>
                ))}
              </div>
            </div>
            <div className="blog-page__banner-card">
              <div className="blog-page__banner-media">
                <img src={featuredStory.image} alt={featuredStory.title} />
              </div>
              <div className="blog-page__banner-meta">
                <span>{featuredStory.tag}</span>
                <span>{featuredStory.meta}</span>
              </div>
            </div>
          </div>
        </section>

        <section className="blog-page__stories" id="stories">
          <div className="blog-page__stories-inner">
            <div className="blog-page__section-head">
              <p className="blog-page__section-kicker">Latest reads</p>
              <h2 className="blog-page__section-title">Fresh ideas for every corner of the home</h2>
              <p className="blog-page__section-sub">
                {blogLoading
                  ? "Loading published stories..."
                  : `${visibleStories.length} ${visibleStories.length === 1 ? "story" : "stories"} ready to explore.`}
              </p>
            </div>
            {blogError && !hasRemotePosts ? (
              <div className="blog-page__empty">
                <p>Showing editorial starter stories while the live blog feed is unavailable.</p>
              </div>
            ) : null}

            {visibleStories.length ? (
              <div className="blog-page__grid">
                {visibleStories.map((story) => (
                  <article
                    key={story.title}
                    className={`blog-page__card${story.featured ? " blog-page__card--featured" : ""}`}
                  >
                    <div className="blog-page__card-media">
                      <img src={story.image} alt={story.title} />
                    </div>
                    <div className="blog-page__card-body">
                      <p className="blog-page__card-tag">{story.tag}</p>
                      <h3 className="blog-page__card-title">{story.title}</h3>
                      <p className="blog-page__card-excerpt">{story.excerpt}</p>
                      <div className="blog-page__card-foot">
                        <span className="blog-page__card-meta">{story.meta}</span>
                        <button type="button" className="blog-page__card-link" onClick={() => openStoryModal(story)}>
                          Read more
                        </button>
                      </div>
                    </div>
                  </article>
                ))}
              </div>
            ) : (
              <div className="blog-page__empty">
                <p>No stories matched your search. Try a room name like Bedroom or Outdoor.</p>
              </div>
            )}
          </div>
        </section>

        <footer className="est-furn-footer blog-page__footer" id="contact">
          <div className="est-furn-footer__inner">
            <div className="est-furn-footer__brand">
              <div className="est-furn-footer__logo">
                <img src="/estimates-logo-white-text-transparent.png?v=1" alt="Get Estimates" className="est-furn-footer__logo-img" />
              </div>
              <p className="est-furn-footer__tagline">
                Elegant furniture, clear estimates, and white-glove delivery for rooms that feel thoughtfully finished.
              </p>
              <div className="est-furn-footer__social">
                <a
                  href="https://www.facebook.com/getestimates.pk/"
                  aria-label="Facebook"
                  target="_blank"
                  rel="noopener noreferrer"
                >
                  <svg viewBox="0 0 24 24" aria-hidden="true">
                    <path d="M22 12.06C22 6.5 17.52 2 12 2S2 6.5 2 12.06c0 5 3.66 9.15 8.44 9.94v-7.03H7.9v-2.91h2.54V9.85c0-2.52 1.49-3.91 3.78-3.91 1.1 0 2.24.2 2.24.2v2.47h-1.26c-1.24 0-1.63.78-1.63 1.57v1.88h2.78l-.44 2.91h-2.34V22c4.78-.79 8.44-4.94 8.44-9.94z" />
                  </svg>
                </a>
                <a href="https://x.com/getestimates" aria-label="X" target="_blank" rel="noopener noreferrer">
                  <svg viewBox="0 0 24 24" aria-hidden="true">
                    <path d="M18.24 2.25h3.31l-7.23 8.26 8.5 11.24h-6.65l-5.21-6.82-5.97 6.82H1.68l7.73-8.84L1.25 2.25h6.82l4.71 6.23 5.46-6.23zm-1.16 17.52h1.83L7.01 4.13H5.04l12.04 15.64z" />
                  </svg>
                </a>
                <a
                  href="https://www.instagram.com/getestimates.pk/"
                  aria-label="Instagram"
                  target="_blank"
                  rel="noopener noreferrer"
                >
                  <svg viewBox="0 0 24 24" aria-hidden="true">
                    <path d="M12 2.16c3.2 0 3.58.01 4.85.07 1.17.05 1.8.25 2.23.41.56.22.96.48 1.38.9.42.42.68.82.9 1.38.16.42.36 1.06.41 2.23.06 1.27.07 1.65.07 4.85s-.01 3.58-.07 4.85c-.05 1.17-.25 1.8-.41 2.23-.22.56-.48.96-.9 1.38-.42.42-.82.68-1.38.9-.42.16-1.06.36-2.23.41-1.27.06-1.65.07-4.85.07s-3.58-.01-4.85-.07c-1.17-.05-1.8-.25-2.23-.41a3.72 3.72 0 01-1.38-.9 3.72 3.72 0 01-.9-1.38c-.16-.42-.36-1.06-.41-2.23-.06-1.27-.07-1.65-.07-4.85s.01-3.58.07-4.85c.05-1.17.25-1.8.41-2.23.22-.56.48-.96.9-1.38.42-.42.82-.68 1.38-.9.42-.16 1.06-.36 2.23-.41C8.42 2.17 8.8 2.16 12 2.16zm0 3.68a6.16 6.16 0 100 12.32 6.16 6.16 0 000-12.32zm0 10.16a4 4 0 110-8 4 4 0 010 8zm6.41-10.4a1.44 1.44 0 11-2.88 0 1.44 1.44 0 012.88 0z" />
                  </svg>
                </a>
              </div>
            </div>

            <div className="est-furn-footer__cols">
              <div className="est-furn-footer__col">
                <h3 className="est-furn-footer__h">Collections</h3>
                <p className="est-furn-footer__text">{FOOTER.collections}</p>
              </div>
              <div className="est-furn-footer__col">
                <h3 className="est-furn-footer__h">Top selling</h3>
                <p className="est-furn-footer__text">{FOOTER.topSelling}</p>
              </div>
              <div className="est-furn-footer__col">
                <h3 className="est-furn-footer__h">Quick links</h3>
                <p className="est-furn-footer__text">{FOOTER.quickLinks}</p>
              </div>
              <div className="est-furn-footer__col">
                <h3 className="est-furn-footer__h">Support</h3>
                <p className="est-furn-footer__text">{FOOTER.support}</p>
              </div>
            </div>

            <div className="est-furn-footer__rule" />
            <div className="est-furn-footer__bottom blog-page__footer-bottom">
              <div className="blog-page__footer-copy">
                <p className="est-furn-footer__copy">{FOOTER.copyright}</p>
                <div className="blog-page__footer-links">
                  <a href="/privacy-policy" className="blog-page__footer-link">
                    Privacy Policy
                  </a>
                  <a href="/terms-conditions" className="blog-page__footer-link">
                    Terms & Conditions
                  </a>
                </div>
              </div>
              <div className="est-furn-footer__social est-furn-footer__social--row">
                <a href="https://www.tiktok.com/@getestimates" aria-label="TikTok" target="_blank" rel="noopener noreferrer">
                  <svg viewBox="0 0 24 24" aria-hidden="true">
                    <path d="M16.6 5.82a4.28 4.28 0 01-1.05-2.82h-3.2v12.7a2.59 2.59 0 01-2.58 2.5 2.59 2.59 0 01-2.59-2.58A2.59 2.59 0 019.77 13c.27 0 .54.04.79.12V9.85a5.8 5.8 0 00-.79-.05A5.79 5.79 0 004 15.62a5.79 5.79 0 005.77 5.78 5.79 5.79 0 005.78-5.78V9.01a7.45 7.45 0 004.35 1.39V7.2a4.3 4.3 0 01-3.3-1.38z" />
                  </svg>
                </a>
                <a href="https://www.google.com/search?q=get+estimates" aria-label="Google" target="_blank" rel="noopener noreferrer">
                  <svg viewBox="0 0 24 24" aria-hidden="true">
                    <path d="M21.35 11.1H12v3.83h5.35c-.23 1.4-.96 2.58-2.04 3.37v2.8h3.3c1.93-1.78 3.04-4.4 3.04-7.51 0-.7-.06-1.37-.18-2.02z" />
                    <path d="M12 22c2.76 0 5.07-.92 6.76-2.49l-3.3-2.56c-.92.62-2.1.98-3.46.98-2.66 0-4.92-1.8-5.73-4.22H2.86v2.65A10 10 0 0012 22z" />
                    <path d="M6.27 13.71a6.01 6.01 0 010-3.82V7.24H2.86a10 10 0 000 9.12l3.41-2.65z" />
                    <path d="M12 5.96c1.5 0 2.85.52 3.91 1.53l2.93-2.93C17.06 2.92 14.75 2 12 2A10 10 0 002.86 7.24l3.41 2.65C7.08 7.76 9.34 5.96 12 5.96z" />
                  </svg>
                </a>
                <a href="mailto:safi.operationskhirki@gmail.com" aria-label="Email" target="_blank" rel="noopener noreferrer">
                  <svg viewBox="0 0 24 24" aria-hidden="true">
                    <path d="M22 6.2c0-1.21-.99-2.2-2.2-2.2H4.2C2.99 4 2 4.99 2 6.2v11.6C2 19.01 2.99 20 4.2 20h15.6c1.21 0 2.2-.99 2.2-2.2V6.2zM19.8 6L12 11.42 4.2 6h15.6zM4 18V8.04l8 5.57 8-5.57V18H4z" />
                  </svg>
                </a>
                <a href="https://discord.gg/getestimates" aria-label="Discord" target="_blank" rel="noopener noreferrer">
                  <svg viewBox="0 0 24 24" aria-hidden="true">
                    <path d="M19.54 5.34A16.1 16.1 0 0015.5 4.1l-.2.4a13.5 13.5 0 014 2.03 13.6 13.6 0 00-11.6 0 13.5 13.5 0 014-2.03l-.2-.4A16.1 16.1 0 004.46 5.34C2.04 8.93 1.39 12.43 1.71 15.88A16.25 16.25 0 006.66 18.4l.4-.55a9.7 9.7 0 01-1.86-.9c.16-.11.3-.23.45-.34a11.6 11.6 0 009.9 0c.15.12.29.23.45.34-.6.36-1.22.66-1.87.9l.4.55a16.2 16.2 0 004.96-2.52c.38-4-.66-7.46-2.74-10.54zM8.5 14c-.78 0-1.42-.72-1.42-1.6 0-.88.63-1.6 1.42-1.6.79 0 1.43.72 1.42 1.6 0 .88-.64 1.6-1.42 1.6zm7 0c-.78 0-1.42-.72-1.42-1.6 0-.88.63-1.6 1.42-1.6.79 0 1.43.72 1.42 1.6 0 .88-.63 1.6-1.42 1.6z" />
                  </svg>
                </a>
                <a href="https://www.youtube.com/@getestimates" aria-label="YouTube" target="_blank" rel="noopener noreferrer">
                  <svg viewBox="0 0 24 24" aria-hidden="true">
                    <path d="M23.5 6.5a3 3 0 00-2.1-2.12C19.55 3.9 12 3.9 12 3.9s-7.55 0-9.4.48A3 3 0 00.5 6.5C0 8.36 0 12 0 12s0 3.64.5 5.5a3 3 0 002.1 2.12c1.85.48 9.4.48 9.4.48s7.55 0 9.4-.48a3 3 0 002.1-2.12C24 15.64 24 12 24 12s0-3.64-.5-5.5zM9.6 15.57V8.43L15.8 12l-6.2 3.57z" />
                  </svg>
                </a>
                <a href="https://www.linkedin.com/company/getestimates" aria-label="LinkedIn" target="_blank" rel="noopener noreferrer">
                  <svg viewBox="0 0 24 24" aria-hidden="true">
                    <path d="M20.45 20.45h-3.56v-5.57c0-1.33-.02-3.04-1.85-3.04-1.85 0-2.13 1.45-2.13 2.94v5.67H9.35V9h3.42v1.56h.05c.48-.9 1.64-1.85 3.37-1.85 3.6 0 4.27 2.37 4.27 5.46v6.28zM5.34 7.43a2.07 2.07 0 110-4.14 2.07 2.07 0 010 4.14zm1.78 13.02H3.55V9h3.57v11.45zM22.22 0H1.77C.79 0 0 .77 0 1.73v20.54C0 23.22.79 24 1.77 24h20.45c.98 0 1.78-.78 1.78-1.73V1.73C24 .77 23.2 0 22.22 0z" />
                  </svg>
                </a>
              </div>
            </div>
          </div>
        </footer>
      </main>

      {activeStory ? (
        <div className="blog-page__modal" role="presentation" onClick={closeStoryModal}>
          <section
            className="blog-page__modal-card"
            role="dialog"
            aria-modal="true"
            aria-labelledby="blog-story-modal-title"
            onClick={(event) => event.stopPropagation()}
          >
            <button type="button" className="blog-page__modal-close" onClick={closeStoryModal} aria-label="Close article">
              ×
            </button>

            <div className="blog-page__modal-media">
              <img src={activeStory.image} alt={activeStory.title} />
            </div>

            <div className="blog-page__modal-body">
              <p className="blog-page__modal-tag">
                {activeStory.tag} <span>{activeStory.meta}</span>
              </p>
              <h2 id="blog-story-modal-title" className="blog-page__modal-title">
                {activeStory.title}
              </h2>
              <p className="blog-page__modal-excerpt">{activeStory.excerpt}</p>

              <div className="blog-page__modal-copy">
                {(activeStory.body || []).map((paragraph) => (
                  <p key={paragraph}>{paragraph}</p>
                ))}
              </div>

              <div className="blog-page__comments">
                <div className="blog-page__comments-head">
                  <h3 className="blog-page__comments-title">Leave a comment</h3>
                  <p className="blog-page__comments-sub">Share your thoughts or ask a question about this design idea.</p>
                </div>

                <form className="blog-page__comment-form" onSubmit={handleCommentSubmit}>
                  <div className="blog-page__comment-grid">
                    <label className="blog-page__field">
                      <span>Name</span>
                      <input
                        type="text"
                        name="name"
                        value={commentForm.name}
                        onChange={handleCommentFieldChange}
                        placeholder="Your name"
                        required
                      />
                    </label>
                    <label className="blog-page__field">
                      <span>Email</span>
                      <input
                        type="email"
                        name="email"
                        value={commentForm.email}
                        onChange={handleCommentFieldChange}
                        placeholder="you@example.com"
                        required
                      />
                    </label>
                  </div>

                  <label className="blog-page__field">
                    <span>Comment</span>
                    <textarea
                      name="comment"
                      value={commentForm.comment}
                      onChange={handleCommentFieldChange}
                      placeholder="Write your comment here"
                      rows={5}
                      required
                    />
                  </label>

                  <button type="submit" className="blog-page__comment-submit">
                    Submit comment
                  </button>
                </form>

                <div className="blog-page__comment-list">
                  {activeStoryComments.length ? (
                    activeStoryComments.map((entry) => (
                      <article key={`${entry.email}-${entry.submittedAt}-${entry.comment}`} className="blog-page__comment-card">
                        <div className="blog-page__comment-meta">
                          <strong>{entry.name}</strong>
                          <span>{entry.submittedAt}</span>
                        </div>
                        <p>{entry.comment}</p>
                      </article>
                    ))
                  ) : (
                    <p className="blog-page__comment-empty">No comments yet. Be the first to start the conversation.</p>
                  )}
                </div>
              </div>
            </div>
          </section>
        </div>
      ) : null}
    </div>
  );
}
