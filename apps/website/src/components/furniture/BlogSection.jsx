import { estimatesAssets as a } from "../../figma/assets";
import { BLOG_POSTS } from "../../data/furnitureDemo";
import { useScrollRevealProgress } from "../../hooks/useScrollRevealProgress";

/** Dark strip scroll-linked: slides in from right (vw). Observer on outer. */
export function BlogSection() {
  const [outerRef, progress, slideUnit] = useScrollRevealProgress();
  const tx = (1 - progress) * 100;

  return (
    <div ref={outerRef} className="est-furn-blog-outer">
      <div className="est-furn-blog-outer__shift" style={{ transform: `translateX(${tx}${slideUnit})` }}>
      <section className="est-furn-blog" id="blog" aria-labelledby="est-furn-blog-title">
        <div className="est-furn-blog__inner">
          <div className="est-furn-blog__head">
            <h2 id="est-furn-blog-title" className="est-furn-blog__title">
              Latest Blog
            </h2>
            <a href="#blog" className="est-furn-blog__all">
              View all blog post
              <img src={a.blogChevron} alt="" width={23} height={22} />
            </a>
          </div>
          <div className="est-furn-blog__cards">
            {BLOG_POSTS.map((post) => (
              <article key={post.title} className="est-furn-blog-card">
                <div className="est-furn-blog-card__media" aria-hidden />
                <p className="est-furn-blog-card__tag">{post.tag}</p>
                <h3 className="est-furn-blog-card__headline">{post.title}</h3>
                {post.cta ? (
                  <div className="est-furn-blog-card__cta-wrap">
                    <button type="button" className="est-furn-btn est-furn-btn--solid">
                      {post.cta}
                    </button>
                    <img className="est-furn-blog-card__ptr" src={a.blogPointer} alt="" width={28} height={28} />
                  </div>
                ) : null}
              </article>
            ))}
          </div>
        </div>
      </section>
      </div>
    </div>
  );
}
