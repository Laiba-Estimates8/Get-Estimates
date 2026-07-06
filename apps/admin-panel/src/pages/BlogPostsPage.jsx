import { useEffect, useMemo, useState } from "react";
import { deleteBlogPost, listBlogPosts, saveBlogPost } from "../firebase/services";
import { toFriendlyError } from "../utils/format";

const EMPTY_FORM = {
  id: "",
  title: "",
  slug: "",
  topic: "Home ideas",
  tag: "Home ideas",
  excerpt: "",
  imageUrl: "/home-furnishing.jpg",
  meta: "",
  status: "draft",
  featured: false,
  bodyText: "",
};

const BLOG_CATEGORY_IMAGES = [
  { keywords: ["living", "lounge", "sofa", "furniture", "furnishing"], imageUrl: "/home-furnishing.jpg" },
  { keywords: ["bed", "bedroom", "wardrobe", "panel", "storage"], imageUrl: "/home-wardrobe-panels.jpg" },
  { keywords: ["dining", "office", "study", "space", "interior", "room"], imageUrl: "/home-space-designer.jpg" },
  { keywords: ["outdoor", "railing", "grill", "balcony", "safety"], imageUrl: "/home-railings-grills.jpg" },
  { keywords: ["entry", "door", "gate", "entrance"], imageUrl: "/home-doors-gate.jpg" },
  { keywords: ["window", "windows", "glass", "lighting"], imageUrl: "/home-windows.jpg" },
  { keywords: ["ceiling", "ceilings", "false ceiling"], imageUrl: "/home-ceilings.jpg" },
  { keywords: ["architecture", "elevation", "floor", "plan"], imageUrl: "/home-architecture.jpg" },
];

function slugify(value) {
  return String(value ?? "")
    .trim()
    .toLowerCase()
    .replace(/&/g, " and ")
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-+|-+$/g, "")
    .slice(0, 90);
}

function imageForBlogCategory(value) {
  const text = String(value ?? "").trim().toLowerCase();
  if (!text) return EMPTY_FORM.imageUrl;
  const match = BLOG_CATEGORY_IMAGES.find((row) => row.keywords.some((keyword) => text.includes(keyword)));
  return match?.imageUrl ?? EMPTY_FORM.imageUrl;
}

function isCategorySuggestedImage(value) {
  const clean = String(value ?? "").trim();
  return !clean || BLOG_CATEGORY_IMAGES.some((row) => row.imageUrl === clean);
}

function postToForm(post) {
  return {
    id: post.id ?? "",
    title: post.title ?? "",
    slug: post.slug ?? post.id ?? "",
    topic: post.topic ?? "Home ideas",
    tag: post.tag ?? post.topic ?? "Home ideas",
    excerpt: post.excerpt ?? "",
    imageUrl: post.imageUrl ?? "/home-furnishing.jpg",
    meta: post.meta ?? "",
    status: post.status === "published" ? "published" : "draft",
    featured: Boolean(post.featured),
    bodyText: post.bodyText ?? (Array.isArray(post.body) ? post.body.join("\n\n") : ""),
  };
}

function BlogPostsPage() {
  const [posts, setPosts] = useState([]);
  const [form, setForm] = useState(EMPTY_FORM);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState("");
  const [message, setMessage] = useState("");

  async function loadPosts() {
    try {
      setLoading(true);
      setError("");
      setPosts(await listBlogPosts());
    } catch (err) {
      setError(toFriendlyError(err, "Failed to load blog posts."));
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    void loadPosts();
  }, []);

  const stats = useMemo(() => {
    const published = posts.filter((post) => post.status === "published").length;
    const drafts = posts.length - published;
    return { total: posts.length, published, drafts };
  }, [posts]);

  function updateField(name, value) {
    setForm((current) => {
      const next = { ...current, [name]: value };
      if (name === "title" && !current.id && (!current.slug || current.slug === slugify(current.title))) {
        next.slug = slugify(value);
      }
      if ((name === "topic" || name === "tag") && isCategorySuggestedImage(current.imageUrl)) {
        next.imageUrl = imageForBlogCategory(value);
      }
      return next;
    });
  }

  async function onSubmit(event) {
    event.preventDefault();
    try {
      setSaving(true);
      setError("");
      setMessage("");
      await saveBlogPost(form, form.id);
      setMessage(form.status === "published" ? "Blog post published." : "Blog draft saved.");
      setForm(EMPTY_FORM);
      await loadPosts();
    } catch (err) {
      setError(toFriendlyError(err, "Failed to save blog post."));
    } finally {
      setSaving(false);
    }
  }

  async function onDelete(post) {
    if (!window.confirm(`Delete "${post.title || post.id}"? This cannot be undone.`)) return;
    try {
      setSaving(true);
      setError("");
      await deleteBlogPost(post.id);
      setMessage("Blog post deleted.");
      if (form.id === post.id) setForm(EMPTY_FORM);
      await loadPosts();
    } catch (err) {
      setError(toFriendlyError(err, "Failed to delete blog post."));
    } finally {
      setSaving(false);
    }
  }

  return (
    <div className="mx-auto flex max-w-7xl flex-col gap-6">
      <div className="flex flex-col gap-3 border-b border-[var(--admin-border-soft)] pb-5">
        <div className="flex flex-wrap items-start justify-between gap-4">
          <div>
            <p className="m-0 text-xs font-bold uppercase tracking-[0.16em] text-[var(--admin-accent-strong)]">
              Website Content
            </p>
            <h2 className="m-0 mt-2 text-3xl font-bold text-[var(--admin-text)]">Blog Manager</h2>
            <p className="m-0 mt-2 max-w-3xl text-sm text-[var(--admin-text-muted)]">
              Write blog posts for the public website. Drafts stay hidden; published posts appear on the website Blog page.
            </p>
          </div>
          <button
            type="button"
            className="rounded-xl border border-[var(--admin-border)] bg-white px-4 py-2 text-sm font-semibold text-[var(--admin-text)] shadow-sm hover:bg-slate-50"
            onClick={loadPosts}
            disabled={loading || saving}
          >
            Refresh
          </button>
        </div>

        <div className="grid gap-3 sm:grid-cols-3">
          {[
            ["Total posts", stats.total],
            ["Published", stats.published],
            ["Drafts", stats.drafts],
          ].map(([label, value]) => (
            <div key={label} className="rounded-xl border border-[var(--admin-border)] bg-white px-4 py-3 shadow-sm">
              <p className="m-0 text-xs font-semibold uppercase tracking-[0.12em] text-[var(--admin-text-muted)]">{label}</p>
              <p className="m-0 mt-1 text-2xl font-bold text-[var(--admin-text)]">{value}</p>
            </div>
          ))}
        </div>
      </div>

      {error ? <div className="alert alert-danger" role="alert">{error}</div> : null}
      {message ? <div className="alert alert-success" role="status">{message}</div> : null}

      <div className="grid gap-6 xl:grid-cols-[minmax(0,1fr)_420px]">
        <form className="rounded-2xl border border-[var(--admin-border)] bg-white p-5 shadow-sm" onSubmit={onSubmit}>
          <div className="mb-5 flex flex-wrap items-center justify-between gap-3">
            <div>
              <h3 className="m-0 text-xl font-bold text-[var(--admin-text)]">
                {form.id ? "Edit blog post" : "Post a blog"}
              </h3>
              <p className="m-0 mt-1 text-sm text-[var(--admin-text-muted)]">Use paragraph breaks in the article body for clean website formatting.</p>
            </div>
            <button
              type="button"
              className="rounded-xl border border-[var(--admin-border)] px-3 py-2 text-sm font-semibold text-[var(--admin-text-muted)]"
              onClick={() => setForm(EMPTY_FORM)}
              disabled={saving}
            >
              New post
            </button>
          </div>

          <div className="grid gap-4 md:grid-cols-2">
            <label className="flex flex-col gap-1 md:col-span-2">
              <span className="text-sm font-semibold text-[var(--admin-text)]">Title</span>
              <input
                className="rounded-xl border border-[var(--admin-border)] px-3 py-2"
                value={form.title}
                onChange={(event) => updateField("title", event.target.value)}
                required
                maxLength={140}
              />
            </label>
            <label className="flex flex-col gap-1">
              <span className="text-sm font-semibold text-[var(--admin-text)]">Slug</span>
              <input
                className="rounded-xl border border-[var(--admin-border)] px-3 py-2"
                value={form.slug}
                onChange={(event) => updateField("slug", slugify(event.target.value))}
                required
              />
            </label>
            <label className="flex flex-col gap-1">
              <span className="text-sm font-semibold text-[var(--admin-text)]">Status</span>
              <select
                className="rounded-xl border border-[var(--admin-border)] px-3 py-2"
                value={form.status}
                onChange={(event) => updateField("status", event.target.value)}
              >
                <option value="draft">Draft</option>
                <option value="published">Published</option>
              </select>
            </label>
            <label className="flex flex-col gap-1">
              <span className="text-sm font-semibold text-[var(--admin-text)]">Topic</span>
              <input
                className="rounded-xl border border-[var(--admin-border)] px-3 py-2"
                value={form.topic}
                onChange={(event) => updateField("topic", event.target.value)}
                maxLength={60}
              />
            </label>
            <label className="flex flex-col gap-1">
              <span className="text-sm font-semibold text-[var(--admin-text)]">Read time</span>
              <input
                className="rounded-xl border border-[var(--admin-border)] px-3 py-2"
                value={form.meta}
                onChange={(event) => updateField("meta", event.target.value)}
                placeholder="Auto-calculated if blank"
                maxLength={30}
              />
            </label>
            <label className="flex flex-col gap-1 md:col-span-2">
              <span className="text-sm font-semibold text-[var(--admin-text)]">Image URL</span>
              <input
                className="rounded-xl border border-[var(--admin-border)] px-3 py-2"
                value={form.imageUrl}
                onChange={(event) => updateField("imageUrl", event.target.value)}
                placeholder="/home-furnishing.jpg or https://..."
              />
              <span className="text-xs text-[var(--admin-text-muted)]">
                Auto-suggested from the topic. Paste a custom URL to override it.
              </span>
            </label>
            <label className="flex flex-col gap-1 md:col-span-2">
              <span className="text-sm font-semibold text-[var(--admin-text)]">Excerpt</span>
              <textarea
                className="min-h-24 rounded-xl border border-[var(--admin-border)] px-3 py-2"
                value={form.excerpt}
                onChange={(event) => updateField("excerpt", event.target.value)}
                maxLength={260}
                required={form.status === "published"}
              />
            </label>
            <label className="flex flex-col gap-1 md:col-span-2">
              <span className="text-sm font-semibold text-[var(--admin-text)]">Article body</span>
              <textarea
                className="min-h-72 rounded-xl border border-[var(--admin-border)] px-3 py-2 leading-7"
                value={form.bodyText}
                onChange={(event) => updateField("bodyText", event.target.value)}
                placeholder={"Write paragraph one.\n\nWrite paragraph two."}
                required={form.status === "published"}
              />
            </label>
          </div>

          <div className="mt-5 flex flex-wrap items-center justify-between gap-3">
            <label className="inline-flex items-center gap-2 text-sm font-semibold text-[var(--admin-text)]">
              <input
                type="checkbox"
                checked={form.featured}
                onChange={(event) => updateField("featured", event.target.checked)}
              />
              Feature this post on the blog hero
            </label>
            <button
              type="submit"
              className="rounded-xl bg-[var(--admin-accent)] px-5 py-2.5 text-sm font-bold text-white hover:bg-[var(--admin-accent-strong)] disabled:opacity-60"
              disabled={saving}
            >
              {saving ? "Saving..." : form.status === "published" ? "Publish post" : "Save draft"}
            </button>
          </div>
        </form>

        <aside className="rounded-2xl border border-[var(--admin-border)] bg-white p-4 shadow-sm">
          <h3 className="m-0 text-lg font-bold text-[var(--admin-text)]">Posts</h3>
          <div className="mt-4 flex max-h-[760px] flex-col gap-3 overflow-y-auto pr-1">
            {loading ? (
              <p className="m-0 text-sm text-[var(--admin-text-muted)]">Loading posts...</p>
            ) : posts.length ? (
              posts.map((post) => (
                <article key={post.id} className="rounded-xl border border-[var(--admin-border-soft)] p-3">
                  <div className="flex items-start justify-between gap-3">
                    <div className="min-w-0">
                      <p className="m-0 truncate text-sm font-bold text-[var(--admin-text)]">{post.title || post.id}</p>
                      <p className="m-0 mt-1 text-xs text-[var(--admin-text-muted)]">{post.status} · {post.topic || "Home ideas"}</p>
                    </div>
                    <span className={`rounded-full px-2 py-1 text-[10px] font-bold uppercase ${post.status === "published" ? "bg-emerald-50 text-emerald-700" : "bg-slate-100 text-slate-600"}`}>
                      {post.status}
                    </span>
                  </div>
                  <p className="m-0 mt-2 line-clamp-2 text-xs leading-5 text-[var(--admin-text-muted)]">{post.excerpt || "No excerpt yet."}</p>
                  <div className="mt-3 flex gap-2">
                    <button
                      type="button"
                      className="rounded-lg border border-[var(--admin-border)] px-3 py-1.5 text-xs font-semibold"
                      onClick={() => setForm(postToForm(post))}
                    >
                      Edit
                    </button>
                    <button
                      type="button"
                      className="rounded-lg border border-red-200 bg-red-50 px-3 py-1.5 text-xs font-semibold text-red-700"
                      onClick={() => onDelete(post)}
                      disabled={saving}
                    >
                      Delete
                    </button>
                  </div>
                </article>
              ))
            ) : (
              <p className="m-0 text-sm text-[var(--admin-text-muted)]">No blog posts yet.</p>
            )}
          </div>
        </aside>
      </div>
    </div>
  );
}

export default BlogPostsPage;
