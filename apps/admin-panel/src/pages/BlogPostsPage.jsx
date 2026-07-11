import { useEffect, useMemo, useState } from "react";
import { listBlogPosts, saveBlogPost } from "../firebase/services";
import { toFriendlyError } from "../utils/format";

function BlogPostsPage() {
  const [posts, setPosts] = useState([]);
  const [loading, setLoading] = useState(true);
  const [publishingId, setPublishingId] = useState("");
  const [error, setError] = useState("");
  const [message, setMessage] = useState("");
  const [activePost, setActivePost] = useState(null);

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

  async function publishPost(post) {
    try {
      setPublishingId(post.id);
      setError("");
      setMessage("");
      await saveBlogPost(
        {
          title: post.title,
          slug: post.slug,
          topic: post.topic,
          tag: post.tag,
          excerpt: post.excerpt,
          imageUrl: post.imageUrl,
          meta: post.meta,
          featured: Boolean(post.featured),
          bodyText: post.bodyText || (Array.isArray(post.body) ? post.body.join("\n\n") : ""),
          status: "published",
          sourceCollection: post.sourceCollection,
          sourceDocId: post.sourceDocId,
          sourceDraftId: post.sourceDraftId,
          sourceDraftCollection: post.sourceDraftCollection,
          sourceCategory: post.sourceCategory,
          sourceSubcategory: post.sourceSubcategory,
          sourceKeywords: post.sourceKeywords,
        },
        post.sourceCollection === "blogsdrafts" ? "" : post.id,
      );
      setMessage(`Published "${post.title}" to website.`);
      await loadPosts();
    } catch (err) {
      setError(toFriendlyError(err, "Failed to publish blog post."));
    } finally {
      setPublishingId("");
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
              All imported and published blogs are shown here in one clean list.
            </p>
          </div>
          <button
            type="button"
            className="rounded-xl border border-[var(--admin-border)] bg-white px-4 py-2 text-sm font-semibold text-[var(--admin-text)] shadow-sm hover:bg-slate-50"
            onClick={loadPosts}
            disabled={loading}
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

      <section className="rounded-2xl border border-[var(--admin-border)] bg-white p-4 shadow-sm">
        <div className="flex flex-wrap items-center justify-between gap-3">
          <div>
            <h3 className="m-0 text-lg font-bold text-[var(--admin-text)]">Blogs</h3>
            <p className="m-0 mt-1 text-sm text-[var(--admin-text-muted)]">
              Source drafts and website posts are shown together with their latest content.
            </p>
          </div>
          {loading ? <p className="m-0 text-sm text-[var(--admin-text-muted)]">Loading...</p> : null}
        </div>

        {posts.length ? (
          <div className="mt-4 grid gap-4 md:grid-cols-2 xl:grid-cols-3">
            {posts.map((post) => (
              <article key={post.id} className="overflow-hidden rounded-2xl border border-[var(--admin-border-soft)] bg-white shadow-sm">
                {post.imageUrl ? (
                  <img
                    className="h-48 w-full border-b border-[var(--admin-border-soft)] object-cover"
                    src={post.imageUrl}
                    alt={post.title || "Blog"}
                    loading="lazy"
                  />
                ) : null}
                <div className="p-4">
                  <div className="flex items-start justify-between gap-3">
                    <div className="min-w-0">
                      <p className="m-0 truncate text-lg font-bold text-[var(--admin-text)]">{post.title || post.id}</p>
                      <p className="m-0 mt-1 text-xs font-semibold text-[var(--admin-accent-strong)]">
                        {post.sourceCollection === "blogsdrafts"
                          ? "Firestore blog draft"
                          : post.sourceDraftId
                            ? "Linked website post"
                            : "Website blog post"}
                      </p>
                    </div>
                    <span
                      className={`rounded-full px-2.5 py-1 text-[10px] font-bold uppercase ${
                        post.status === "published" ? "bg-emerald-50 text-emerald-700" : "bg-slate-100 text-slate-600"
                      }`}
                    >
                      {post.status}
                    </span>
                  </div>

                  <div className="mt-3 flex flex-wrap gap-2">
                    {[post.topic, post.sourceCategory, post.sourceSubcategory].filter(Boolean).map((label) => (
                      <span
                        key={`${post.id}-${label}`}
                        className="rounded-full border border-[var(--admin-border)] bg-slate-50 px-2.5 py-1 text-[11px] font-semibold text-[var(--admin-text-muted)]"
                      >
                        {label}
                      </span>
                    ))}
                  </div>

                  <p className="m-0 mt-3 text-sm leading-6 text-[var(--admin-text-muted)]">
                    {post.excerpt || "No excerpt available."}
                  </p>

                  <div className="mt-3 flex flex-wrap items-center gap-x-3 gap-y-1 text-xs text-[var(--admin-text-muted)]">
                    {post.meta ? <span>{post.meta}</span> : null}
                    {post.slug ? <span className="truncate">Slug: {post.slug}</span> : null}
                  </div>

                  {Array.isArray(post.sourceKeywords) && post.sourceKeywords.length ? (
                    <div className="mt-3 flex flex-wrap gap-1.5">
                      {post.sourceKeywords.slice(0, 6).map((keyword) => (
                        <span
                          key={`${post.id}-${keyword}`}
                          className="rounded-full bg-[rgba(79,150,114,0.08)] px-2 py-1 text-[11px] font-medium text-[var(--admin-accent-strong)]"
                        >
                          {keyword}
                        </span>
                      ))}
                    </div>
                  ) : null}

                  <div className="mt-4 flex flex-wrap gap-2">
                    <button
                      type="button"
                      className="rounded-xl border border-[var(--admin-border)] bg-white px-3 py-2 text-sm font-semibold text-[var(--admin-text)] hover:bg-slate-50"
                      onClick={() => setActivePost(post)}
                    >
                      Read full
                    </button>
                    {post.status !== "published" ? (
                      <button
                        type="button"
                        className="rounded-xl bg-[var(--admin-accent)] px-3 py-2 text-sm font-bold text-white hover:bg-[var(--admin-accent-strong)] disabled:opacity-60"
                        onClick={() => void publishPost(post)}
                        disabled={publishingId === post.id}
                      >
                        {publishingId === post.id ? "Publishing..." : "Publish to website"}
                      </button>
                    ) : null}
                  </div>
                </div>
              </article>
            ))}
          </div>
        ) : loading ? null : (
          <div className="mt-4 rounded-xl border border-dashed border-[var(--admin-border)] px-4 py-8 text-center text-sm text-[var(--admin-text-muted)]">
            No blogs found yet.
          </div>
        )}
      </section>

      {activePost ? (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-slate-950/60 p-4"
          role="presentation"
          onClick={() => setActivePost(null)}
        >
          <div
            className="max-h-[90vh] w-full max-w-3xl overflow-y-auto rounded-2xl bg-white shadow-2xl"
            role="dialog"
            aria-modal="true"
            aria-labelledby="admin-blog-preview-title"
            onClick={(event) => event.stopPropagation()}
          >
            {activePost.imageUrl ? (
              <img
                className="h-64 w-full border-b border-[var(--admin-border-soft)] object-cover"
                src={activePost.imageUrl}
                alt={activePost.title || "Blog"}
              />
            ) : null}
            <div className="p-6">
              <div className="flex items-start justify-between gap-4">
                <div>
                  <p className="m-0 text-xs font-bold uppercase tracking-[0.12em] text-[var(--admin-accent-strong)]">
                    {activePost.status === "published" ? "Website blog post" : "Draft blog post"}
                  </p>
                  <h3 id="admin-blog-preview-title" className="m-0 mt-2 text-2xl font-bold text-[var(--admin-text)]">
                    {activePost.title}
                  </h3>
                </div>
                <button
                  type="button"
                  className="rounded-xl border border-[var(--admin-border)] bg-white px-3 py-2 text-sm font-semibold text-[var(--admin-text)] hover:bg-slate-50"
                  onClick={() => setActivePost(null)}
                >
                  Close
                </button>
              </div>

              <div className="mt-3 flex flex-wrap gap-2">
                {[activePost.topic, activePost.sourceCategory, activePost.sourceSubcategory].filter(Boolean).map((label) => (
                  <span
                    key={`preview-${activePost.id}-${label}`}
                    className="rounded-full border border-[var(--admin-border)] bg-slate-50 px-2.5 py-1 text-[11px] font-semibold text-[var(--admin-text-muted)]"
                  >
                    {label}
                  </span>
                ))}
              </div>

              {activePost.excerpt ? (
                <p className="m-0 mt-4 text-sm leading-7 text-[var(--admin-text-muted)]">{activePost.excerpt}</p>
              ) : null}

              <div className="mt-5 space-y-4">
                {(Array.isArray(activePost.body) && activePost.body.length
                  ? activePost.body
                  : String(activePost.bodyText ?? "")
                      .split(/\n{2,}/)
                      .map((item) => item.trim())
                      .filter(Boolean)
                ).map((paragraph, index) => (
                  <p key={`${activePost.id}-body-${index}`} className="m-0 text-sm leading-7 text-[var(--admin-text)]">
                    {paragraph}
                  </p>
                ))}
              </div>

              <div className="mt-6 flex flex-wrap gap-2">
                {activePost.status !== "published" ? (
                  <button
                    type="button"
                    className="rounded-xl bg-[var(--admin-accent)] px-4 py-2.5 text-sm font-bold text-white hover:bg-[var(--admin-accent-strong)] disabled:opacity-60"
                    onClick={() => void publishPost(activePost)}
                    disabled={publishingId === activePost.id}
                  >
                    {publishingId === activePost.id ? "Publishing..." : "Publish to website"}
                  </button>
                ) : null}
              </div>
            </div>
          </div>
        </div>
      ) : null}
    </div>
  );
}

export default BlogPostsPage;
