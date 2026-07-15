import { useEffect, useMemo, useState } from "react";
import {
  loadFabricatorPublicProfile,
  submitFabricatorPublicReview,
} from "../../lib/fabricatorProfilesApi";
import "./FabricatorPublicProfilePage.css";

function formatRating(value) {
  const rating = Number(value) || 0;
  return rating > 0 ? rating.toFixed(1) : "New";
}

function formatReviewCount(value) {
  const count = Number(value) || 0;
  return `${count} review${count === 1 ? "" : "s"}`;
}

function formatSubmittedAt(value) {
  if (!value) return "Recently";
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return "Recently";
  return new Intl.DateTimeFormat("en-PK", {
    day: "numeric",
    month: "short",
    year: "numeric",
  }).format(date);
}

function StarRow({ rating }) {
  const safeRating = Math.max(0, Math.min(5, Math.round(Number(rating) || 0)));
  return (
    <div className="fabricator-public-stars" aria-label={`${safeRating} out of 5 stars`}>
      {[1, 2, 3, 4, 5].map((value) => (
        <span
          key={value}
          className={
            value <= safeRating
              ? "fabricator-public-stars__star fabricator-public-stars__star--filled"
              : "fabricator-public-stars__star"
          }
        >
          {value <= safeRating ? "★" : "☆"}
        </span>
      ))}
    </div>
  );
}

function ReviewCard({ review, badge }) {
  return (
    <article className="fabricator-public-review-card">
      <div className="fabricator-public-review-card__top">
        <div>
          <h4>{review.reviewerName}</h4>
          <p>{review.city || "Pakistan"}</p>
        </div>
        <div className="fabricator-public-review-card__meta">
          <StarRow rating={review.rating} />
          <span>{formatSubmittedAt(review.submittedAt)}</span>
        </div>
      </div>
      {badge ? <span className="fabricator-public-review-card__badge">{badge}</span> : null}
      {review.projectTitle ? (
        <p className="fabricator-public-review-card__project">{review.projectTitle}</p>
      ) : null}
      <p className="fabricator-public-review-card__body">{review.reviewText}</p>
    </article>
  );
}

function SectionHeader({ eyebrow, title, body, action }) {
  return (
    <div className="fabricator-public-section__header">
      <div>
        <span className="fabricator-public-section__eyebrow">{eyebrow}</span>
        <h2>{title}</h2>
        {body ? <p>{body}</p> : null}
      </div>
      {action}
    </div>
  );
}

function EmptyState({ title, body }) {
  return (
    <div className="fabricator-public-empty">
      <h3>{title}</h3>
      <p>{body}</p>
    </div>
  );
}

function SafeImage({ src, alt, fallback }) {
  const [failedSrc, setFailedSrc] = useState("");
  const failed = Boolean(src) && failedSrc === src;

  if (!src || failed) return fallback;
  return <img src={src} alt={alt} loading="lazy" onError={() => setFailedSrc(src)} />;
}

export function FabricatorPublicProfilePage({ slug }) {
  const [profile, setProfile] = useState(null);
  const [errorMessage, setErrorMessage] = useState("");
  const [isLoading, setIsLoading] = useState(true);
  const [submitError, setSubmitError] = useState("");
  const [submitSuccess, setSubmitSuccess] = useState("");
  const [isSubmitting, setIsSubmitting] = useState(false);
  const [formData, setFormData] = useState({
    displayName: "",
    city: "",
    rating: 5,
    reviewText: "",
  });

  useEffect(() => {
    let isActive = true;

    async function run() {
      setIsLoading(true);
      setErrorMessage("");

      try {
        const nextProfile = await loadFabricatorPublicProfile(slug);
        if (!isActive) return;
        setProfile(nextProfile);
      } catch (error) {
        if (!isActive) return;
        setProfile(null);
        setErrorMessage(
          error instanceof Error
            ? error.message
            : "We could not load this fabricator profile right now.",
        );
      } finally {
        if (isActive) {
          setIsLoading(false);
        }
      }
    }

    run();

    return () => {
      isActive = false;
    };
  }, [slug]);

  useEffect(() => {
    if (!profile) {
      document.title = "Fabricator Profile | Get Estimates";
      return;
    }

    document.title = `${profile.displayName} | Get Estimates`;
  }, [profile]);

  const canSubmitPublicReview = useMemo(() => {
    if (!profile?.publicReviewsEnabled) return false;
    const cap = Number(profile.publicReviewsDailyCap) || 0;
    if (cap <= 0) return true;
    return (Number(profile.publicReviewsDailyReceived) || 0) < cap;
  }, [profile]);

  async function handleSubmit(event) {
    event.preventDefault();
    if (!profile) return;

    const displayName = formData.displayName.trim();
    const reviewText = formData.reviewText.trim();
    const city = formData.city.trim();
    const rating = Number(formData.rating) || 0;

    if (!displayName || !reviewText || rating < 1 || rating > 5) {
      setSubmitError("Please complete your name, rating, and review before submitting.");
      setSubmitSuccess("");
      return;
    }

    setIsSubmitting(true);
    setSubmitError("");
    setSubmitSuccess("");

    try {
      const submission = await submitFabricatorPublicReview({
        fabricatorId: profile.id,
        fabricatorSlug: profile.slug,
        displayName,
        reviewText,
        city,
        rating,
      });

      const optimisticReview = submission.review ?? {
        id: `local-${Date.now()}`,
        reviewerName: displayName,
        city,
        rating,
        reviewText,
        submittedAt: new Date().toISOString(),
      };

      setProfile((current) => {
        if (!current) return current;
        const nextCount = (Number(current.publicStats?.reviewCount) || 0) + 1;
        const currentAverage = Number(current.publicStats?.averageRating) || 0;
        const calculatedAverage = ((currentAverage * (nextCount - 1)) + rating) / nextCount;

        return {
          ...current,
          publicReviews: [optimisticReview, ...(current.publicReviews ?? [])],
          publicStats: submission.publicStats ?? {
            averageRating: calculatedAverage,
            reviewCount: nextCount,
          },
          publicReviewsDailyReceived: Number(submission.publicReviewsDailyReceived) ||
            (Number(current.publicReviewsDailyReceived) || 0) + 1,
        };
      });

      setFormData({
        displayName: "",
        city: "",
        rating: 5,
        reviewText: "",
      });
      setSubmitSuccess("Thanks. Your public review has been added.");
    } catch (error) {
      setSubmitError(
        error instanceof Error
          ? error.message
          : "We could not save your review right now.",
      );
    } finally {
      setIsSubmitting(false);
    }
  }

  if (isLoading) {
    return (
      <div className="fabricator-public-page fabricator-public-page--state">
        <div className="fabricator-public-status-card">
          <p>Loading fabricator profile...</p>
        </div>
      </div>
    );
  }

  if (errorMessage) {
    return (
      <div className="fabricator-public-page fabricator-public-page--state">
        <div className="fabricator-public-status-card">
          <h1>Profile unavailable</h1>
          <p>{errorMessage}</p>
          <div className="fabricator-public-status-card__actions">
            <button className="fabricator-public-button" type="button" onClick={() => window.location.reload()}>
              Try again
            </button>
            <a className="fabricator-public-button fabricator-public-button--secondary" href="/">
              Back to Get Estimates
            </a>
          </div>
        </div>
      </div>
    );
  }

  return (
    <div className="fabricator-public-page">
      <header className="fabricator-public-hero">
        <div className="fabricator-public-hero__backdrop" />
        <div className="fabricator-public-shell fabricator-public-hero__content">
          <a className="fabricator-public-hero__home" href="/">
            Get Estimates
          </a>
          <div className="fabricator-public-hero__grid">
            <div className="fabricator-public-hero__identity">
              <div className="fabricator-public-hero__avatar">
                <SafeImage
                  src={profile.profileImageUrl}
                  alt={`${profile.displayName} profile`}
                  fallback={<span aria-hidden="true">{profile.displayName.slice(0, 1).toUpperCase()}</span>}
                />
              </div>
              <div>
                <span className="fabricator-public-section__eyebrow">
                  Public fabricator profile
                </span>
                <h1>{profile.displayName}</h1>
                <p className="fabricator-public-hero__subtitle">
                  {profile.categoryLabel}
                  {profile.city ? ` in ${profile.city}` : ""}
                </p>
                <p className="fabricator-public-hero__about">{profile.about}</p>
                <div className="fabricator-public-hero__actions">
                  <a
                    className="fabricator-public-button"
                    href="https://getestimates.pk"
                    target="_blank"
                    rel="noreferrer"
                  >
                    Start your project
                  </a>
                  <a
                    className="fabricator-public-button fabricator-public-button--secondary"
                    href={`getestimates://fabricator/${profile.slug}`}
                  >
                    Open in app
                  </a>
                </div>
              </div>
            </div>
            <div className="fabricator-public-hero__stats">
              <div className="fabricator-public-stat-card">
                <span>Public rating</span>
                <strong>{formatRating(profile.publicStats.averageRating)}</strong>
                <p>{formatReviewCount(profile.publicStats.reviewCount)}</p>
              </div>
              <div className="fabricator-public-stat-card">
                <span>Homeowner rating</span>
                <strong>{formatRating(profile.homeownerStats.averageRating)}</strong>
                <p>{formatReviewCount(profile.homeownerStats.reviewCount)}</p>
              </div>
              <div className="fabricator-public-stat-card">
                <span>Past projects</span>
                <strong>{profile.pastProjects.length}</strong>
                <p>Shared by fabricator</p>
              </div>
            </div>
          </div>
        </div>
      </header>

      <main className="fabricator-public-shell fabricator-public-main">
        {profile.unavailableSections?.length ? (
          <div className="fabricator-public-section-warning" role="status">
            The profile loaded, but {profile.unavailableSections.join(", ")} could not be refreshed. Please try again shortly.
          </div>
        ) : null}
        <section className="fabricator-public-section">
          <SectionHeader
            eyebrow="About"
            title="Profile overview"
            body="Visitors can read the profile, see public feedback, and compare it with verified homeowner reviews from completed work."
          />
          <div className="fabricator-public-overview">
            <div className="fabricator-public-panel">
              <h3>What this profile shows</h3>
              <ul className="fabricator-public-list">
                <li>Public reviews from anyone who has interacted with this fabricator.</li>
                <li>Verified homeowner reviews tied to a real project inside Get Estimates.</li>
                <li>Past project highlights shared by the fabricator.</li>
              </ul>
            </div>
            <div className="fabricator-public-panel">
              <h3>Review policy</h3>
              <ul className="fabricator-public-list">
                <li>Public reviews are shown separately and do not replace verified project reviews.</li>
                <li>Homeowner reviews represent project-based feedback inside the app.</li>
                <li>Get Estimates can enable, disable, or cap public review intake for this profile.</li>
              </ul>
            </div>
          </div>
        </section>

        <section className="fabricator-public-section">
          <SectionHeader
            eyebrow="Portfolio"
            title="Past projects"
            body="These are the jobs the fabricator has chosen to highlight publicly."
          />
          {profile.pastProjects.length ? (
            <div className="fabricator-public-project-grid">
              {profile.pastProjects.map((project) => (
                <article key={project.id} className="fabricator-public-project-card">
                  <div className="fabricator-public-project-card__image">
                    <SafeImage
                      src={project.imageUrl}
                      alt={project.title}
                      fallback={<span>Project preview</span>}
                    />
                  </div>
                  <div className="fabricator-public-project-card__body">
                    <h3>{project.title}</h3>
                    <p>{project.summary || "Project details will be shared here soon."}</p>
                  </div>
                </article>
              ))}
            </div>
          ) : (
            <EmptyState
              title="No public projects yet"
              body="This fabricator has not shared portfolio items on the profile yet."
            />
          )}
        </section>

        <section className="fabricator-public-section">
          <SectionHeader
            eyebrow="Public reviews"
            title="Public feedback"
            body="This section is open for public feedback and stays separate from project-based homeowner reviews."
          />
          <div className="fabricator-public-review-layout">
            <div className="fabricator-public-panel">
              <div className="fabricator-public-rating-summary">
                <div>
                  <span className="fabricator-public-rating-summary__label">Average rating</span>
                  <strong>{formatRating(profile.publicStats.averageRating)}</strong>
                </div>
                <div>
                  <span className="fabricator-public-rating-summary__label">Review count</span>
                  <p>{formatReviewCount(profile.publicStats.reviewCount)}</p>
                </div>
              </div>
              {profile.publicReviews.length ? (
                <div className="fabricator-public-review-stack">
                  {profile.publicReviews.map((review) => (
                    <ReviewCard key={review.id} review={review} badge="Public review" />
                  ))}
                </div>
              ) : (
                <EmptyState
                  title="No public reviews yet"
                  body="Be the first visitor to share feedback about this fabricator."
                />
              )}
            </div>

            <form className="fabricator-public-panel fabricator-public-form" onSubmit={handleSubmit}>
              <h3>Leave a public review</h3>
              <p>
                Anyone can leave a public review here. Verified homeowner reviews stay in a separate
                card below.
              </p>
              {!profile.publicReviewsEnabled ? (
                <div className="fabricator-public-note">
                  Public reviews are currently disabled for this profile.
                </div>
              ) : null}
              {profile.publicReviewsEnabled && !canSubmitPublicReview ? (
                <div className="fabricator-public-note">
                  The public review limit for today has been reached. Please try again later.
                </div>
              ) : null}
              <label>
                Your name
                <input
                  type="text"
                  value={formData.displayName}
                  onChange={(event) =>
                    setFormData((current) => ({ ...current, displayName: event.target.value }))
                  }
                  placeholder="Enter your name"
                  disabled={!canSubmitPublicReview || isSubmitting}
                />
              </label>
              <label>
                City
                <input
                  type="text"
                  value={formData.city}
                  onChange={(event) =>
                    setFormData((current) => ({ ...current, city: event.target.value }))
                  }
                  placeholder="Lahore"
                  disabled={!canSubmitPublicReview || isSubmitting}
                />
              </label>
              <label>
                Rating
                <span className="fabricator-public-rating-picker">
                  <span className="fabricator-public-rating-picker__stars" role="radiogroup" aria-label="Review rating">
                    {[1, 2, 3, 4, 5].map((value) => (
                      <button
                        key={value}
                        type="button"
                        role="radio"
                        aria-checked={formData.rating === value}
                        aria-label={`${value} star${value === 1 ? "" : "s"}`}
                        className={
                          value <= formData.rating
                            ? "fabricator-public-rating-picker__star fabricator-public-rating-picker__star--selected"
                            : "fabricator-public-rating-picker__star"
                        }
                        onClick={() =>
                          setFormData((current) => ({ ...current, rating: value }))
                        }
                        disabled={!canSubmitPublicReview || isSubmitting}
                      >
                        {value <= formData.rating ? "★" : "☆"}
                      </button>
                    ))}
                  </span>
                  <strong>{formData.rating} out of 5 selected</strong>
                </span>
              </label>
              <label>
                Review
                <textarea
                  rows="5"
                  value={formData.reviewText}
                  onChange={(event) =>
                    setFormData((current) => ({ ...current, reviewText: event.target.value }))
                  }
                  placeholder="Share your experience with this fabricator"
                  disabled={!canSubmitPublicReview || isSubmitting}
                />
              </label>
              {submitError ? <p className="fabricator-public-form__error">{submitError}</p> : null}
              {submitSuccess ? (
                <p className="fabricator-public-form__success">{submitSuccess}</p>
              ) : null}
              <button
                type="submit"
                className="fabricator-public-button"
                disabled={!canSubmitPublicReview || isSubmitting}
              >
                {isSubmitting ? "Submitting..." : "Submit public review"}
              </button>
            </form>
          </div>
        </section>

        <section className="fabricator-public-section">
          <SectionHeader
            eyebrow="Verified reviews"
            title="Homeowner reviews"
            body="These reviews come from homeowners who had a real project with this fabricator inside the app."
          />
          <div className="fabricator-public-panel">
            <div className="fabricator-public-rating-summary">
              <div>
                <span className="fabricator-public-rating-summary__label">Average rating</span>
                <strong>{formatRating(profile.homeownerStats.averageRating)}</strong>
              </div>
              <div>
                <span className="fabricator-public-rating-summary__label">Review count</span>
                <p>{formatReviewCount(profile.homeownerStats.reviewCount)}</p>
              </div>
            </div>
            {profile.homeownerReviews.length ? (
              <div className="fabricator-public-review-stack">
                {profile.homeownerReviews.map((review) => (
                  <ReviewCard key={review.id} review={review} badge="Verified homeowner review" />
                ))}
              </div>
            ) : (
              <EmptyState
                title="No homeowner reviews yet"
                body="Once a homeowner leaves project-based feedback in the app, it will appear here."
              />
            )}
          </div>
        </section>
      </main>
    </div>
  );
}
