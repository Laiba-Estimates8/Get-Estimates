import { useEffect, useMemo, useState } from "react";
import { BLOG_POSTS } from "../../data/furnitureDemo";
import { useScrollRevealProgress } from "../../hooks/useScrollRevealProgress";
import { fetchPublishedBlogPosts } from "../../lib/blogPostsApi";

/** Dark strip scroll-linked: slides in from right (vw). Observer on outer. */
export function BlogSection() {
  const [outerRef, progress, slideUnit] = useScrollRevealProgress({
    endLineRatio: 0.42,
    easing: 0.36,
  });
  const [remotePosts, setRemotePosts] = useState([]);

  useEffect(() => {
    let alive = true;
    fetchPublishedBlogPosts()
      .then((result) => {
        if (!alive) return;
        setRemotePosts(Array.isArray(result?.posts) ? result.posts.slice(0, 2) : []);
      })
      .catch(() => {
        if (!alive) return;
        setRemotePosts([]);
      });

    return () => {
      alive = false;
    };
  }, []);

  const posts = useMemo(() => {
    const livePosts = remotePosts.map((post) => ({
      id: post.id || post.title,
      title: post.title,
      tag: (post.tag || post.topic || "Home ideas").toUpperCase(),
      image: post.image,
      cta: "Learn more",
      href: "/blog",
    }));

    const fallbackPosts = BLOG_POSTS.map((post) => ({
      ...post,
      id: post.title,
      cta: post.cta || "Learn more",
      href: "/blog",
    }));

    return [...livePosts, ...fallbackPosts]
      .filter(
        (post, index, collection) => collection.findIndex((entry) => entry.id === post.id) === index,
      )
      .slice(0, 2);
  }, [remotePosts]);

  const tx = (1 - progress) * 70;
  const motionStyle = {
    transform: `translateX(${tx}${slideUnit}) translateY(${(1 - progress) * 12}px) scale(${0.96 + progress * 0.04}) rotate(${(1 - progress) * 0.45}deg)`,
    opacity: 0.34 + progress * 0.66,
  };

  return (
    <div ref={outerRef} className="est-furn-blog-outer">
      <div className="est-furn-blog-outer__shift" style={motionStyle}>
      <section className="est-furn-blog" id="blog" aria-labelledby="est-furn-blog-title">
        <div className="est-furn-blog__inner">
          <div className="est-furn-blog__head">
            <h2 id="est-furn-blog-title" className="est-furn-blog__title">
              Latest Blog
            </h2>
            <a href="/blog" className="est-furn-blog__all">
              View all blog post
              <svg viewBox="0 0 24 24" aria-hidden="true" className="est-furn-blog__all-icon">
                <path
                  d="M8.25 5.25a.75.75 0 0 0 0 1.5h5.69l-8.47 8.47a.75.75 0 1 0 1.06 1.06L15 7.81v5.69a.75.75 0 0 0 1.5 0V6a.75.75 0 0 0-.75-.75h-7.5Z"
                  fill="currentColor"
                />
              </svg>
            </a>
          </div>
          <div className="est-furn-blog__cards">
            {posts.map((post) => (
              <article key={post.title} className="est-furn-blog-card">
                <div className="est-furn-blog-card__media">
                  {post.image ? <img src={post.image} alt={post.title} /> : null}
                </div>
                <div className="est-furn-blog-card__body">
                  <p className="est-furn-blog-card__tag">{post.tag}</p>
                  <h3 className="est-furn-blog-card__headline">{post.title}</h3>
                  {post.cta ? (
                    <div className="est-furn-blog-card__cta-wrap">
                      <a href={post.href} className="est-furn-btn est-furn-btn--solid">
                        {post.cta}
                        <span className="visually-hidden"> about {post.title}</span>
                        <svg viewBox="0 0 24 24">
                          <path
                            d="M8.22 6.22a.75.75 0 0 1 1.06 0L15 11.94V8.25a.75.75 0 0 1 1.5 0v5.5a.75.75 0 0 1-.75.75h-5.5a.75.75 0 0 1 0-1.5h3.69L8.22 7.28a.75.75 0 0 1 0-1.06Z"
                            fill="currentColor"
                          />
                        </svg>
                      </a>
                    </div>
                  ) : null}
                </div>
              </article>
            ))}
          </div>
        </div>
      </section>
      </div>
    </div>
  );
}
