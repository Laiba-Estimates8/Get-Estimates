import { useState } from "react";
import { getHomeownerAppPictures, uploadHomeownerAppPicture } from "../firebase/services";
import defaultHomeownerHeroHeader from "../../../../assets/images/home_owner_header_bg.png";
import defaultBanner0 from "../../../../apps/homeowner-app/assets/images/onboarding_page_2_hero.png";
import defaultBanner1 from "../../../../assets/images/young_logo_bg.png";
import defaultBanner2 from "../../../../assets/images/ls_page_1_bg.png";

function GalleryPage() {
  const [selectedApp, setSelectedApp] = useState("");
  const [homeownerPictures, setHomeownerPictures] = useState(null);
  const [uploadingSlot, setUploadingSlot] = useState("");
  const [imageDims, setImageDims] = useState({});
  const [pendingFiles, setPendingFiles] = useState({});
  const [message, setMessage] = useState("");
  const [error, setError] = useState("");

  const homeownerSlots = [
    { key: "homepage_hero_header_image", label: "Homepage Hero Header Image" },
    { key: "homepage_ad_banner", label: "Homepage ad banner" },
    { key: "window_estimate_header_image", label: "Window Estimate Header Image" },
    { key: "aluminum_panel_header_image", label: "Aluminum Panel Header Image" },
  ];

  async function ensureHomeownerPicturesLoaded() {
    if (homeownerPictures) return;
    const data = await getHomeownerAppPictures();
    setHomeownerPictures(data);
  }

  async function onUploadSlot(slotKey, file) {
    if (!file) return;
    setUploadingSlot(slotKey);
    setError("");
    setMessage("");
    try {
      await uploadHomeownerAppPicture({ slotKey, file });
      const next = await getHomeownerAppPictures();
      setHomeownerPictures(next);
      setPendingFiles((prev) => {
        const nextMap = { ...(prev || {}) };
        delete nextMap[slotKey];
        return nextMap;
      });
      setMessage("Image uploaded.");
    } catch (e) {
      setError(e instanceof Error ? e.message : "Upload failed.");
    } finally {
      setUploadingSlot("");
    }
  }

  function setDims(slotKey, w, h) {
    if (!w || !h) return;
    setImageDims((prev) => {
      const nextKey = String(slotKey || "");
      const next = { ...(prev || {}) };
      next[nextKey] = { w, h };
      return next;
    });
  }

  function resolveSlotRecord(slotKey) {
    return (
      homeownerPictures?.[slotKey] ??
      homeownerPictures?.[String(slotKey).replace(/[^a-z0-9]+/gi, "_").toLowerCase()] ??
      null
    );
  }

  function UploadBox({ slotKey, disabled, size }) {
    const pending = pendingFiles?.[slotKey] ?? null;
    return (
      <div
        className="opt-drop"
        style={{
          width: size?.w ?? "100%",
          height: size?.h ?? "auto",
          maxHeight: size?.h ?? 220,
          aspectRatio: "auto",
          cursor: disabled ? "not-allowed" : "pointer",
        }}
      >
        <input
          className="opt-drop-input"
          type="file"
          accept="image/*"
          disabled={disabled}
          onChange={(e) => {
            const file = e.target.files?.[0] ?? null;
            if (file) {
              setPendingFiles((prev) => ({ ...(prev || {}), [slotKey]: file }));
            }
            e.currentTarget.value = "";
          }}
        />
        <div style={{ display: "grid", placeItems: "center", gap: 10, padding: 12 }}>
          <div className="opt-drop-plus">+</div>
          <div className="muted small">
            {disabled ? "Uploading…" : pending ? `Selected: ${pending.name}` : "Choose image"}
          </div>
        </div>
      </div>
    );
  }

  return (
    <>
      <header className="section">
        <h2>App Pictures</h2>
      </header>
      <div className="card">
        <div className="flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between">
          <div className="inline-flex w-full rounded-xl border border-[var(--admin-border)] bg-white/70 p-1 sm:w-auto">
            <button
              type="button"
              className={[
                "flex-1 rounded-lg px-4 py-2 text-sm font-semibold transition sm:flex-none",
                selectedApp === "homeowner"
                  ? "bg-white text-[var(--admin-text)] shadow-sm"
                  : "bg-transparent text-[var(--admin-text-muted)] hover:text-[var(--admin-text)]",
              ].join(" ")}
              onClick={async () => {
                setSelectedApp("homeowner");
                await ensureHomeownerPicturesLoaded();
              }}
            >
              Home Owner App
            </button>
            <button
              type="button"
              className="flex-1 cursor-not-allowed rounded-lg px-4 py-2 text-sm font-semibold text-[var(--admin-text-muted)] opacity-60 sm:flex-none"
              disabled
              aria-disabled="true"
              title="Disabled for now"
            >
              Fabricator App
            </button>
          </div>
          <p className="muted small m-0">Fabricator app slot uploads are disabled for now.</p>
        </div>
      </div>

      {selectedApp === "homeowner" ? (
        <div className="card" style={{ marginTop: 12 }}>
          {message ? (
            <p className="mb-3 rounded-xl border border-emerald-200 bg-emerald-50 px-3 py-2 text-sm text-emerald-800">
              {message}
            </p>
          ) : null}
          {error ? <p className="error">{error}</p> : null}

          <div style={{ display: "grid", gap: 12 }}>
            {homeownerSlots.map((slot) => {
              const isHero = slot.key === "homepage_hero_header_image";
              const isBanner = slot.key === "homepage_ad_banner";
              const isWindowHeader = slot.key === "window_estimate_header_image";

              const current = resolveSlotRecord(slot.key);
              const currentUrl = current?.imageUrl ?? "";
              const dims = imageDims?.[slot.key] ?? null;
              const fallbackUrl = isHero ? defaultHomeownerHeroHeader : "";
              const previewUrl = currentUrl || fallbackUrl;
              const pending = pendingFiles?.[slot.key] ?? null;

              if (isBanner) {
                const bannerSlots = [
                  {
                    key: "homepage_ad_banner_0",
                    label: "Banner 1",
                    fallback: defaultBanner0,
                  },
                  {
                    key: "homepage_ad_banner_1",
                    label: "Banner 2",
                    fallback: defaultBanner1,
                  },
                  {
                    key: "homepage_ad_banner_2",
                    label: "Banner 3",
                    fallback: defaultBanner2,
                  },
                ];

                return (
                  <div key={slot.key} className="card">
                    <h3 className="m-0 mb-3 text-sm font-semibold text-[var(--admin-text)]">{slot.label}</h3>

                    <div className="grid gap-4">
                      {bannerSlots.map((b) => {
                        const rec = resolveSlotRecord(b.key);
                        const url = rec?.imageUrl ?? "";
                        const preview = url || b.fallback;
                        const dims = imageDims?.[b.key] ?? null;
                        const pending = pendingFiles?.[b.key] ?? null;
                        const size = { w: 311, h: 165 };

                        return (
                          <div key={b.key} className="grid gap-4 lg:grid-cols-[minmax(0,1fr)_311px] lg:items-start">
                            <div className="min-w-0">
                              <div className="grid gap-2">
                                <h4 className="m-0 text-sm font-semibold text-[var(--admin-text)]">{b.label}</h4>
                                <div className="overflow-hidden rounded-xl border border-[var(--admin-border)] bg-white/70">
                                  <img
                                    src={preview}
                                    alt=""
                                    onLoad={(e) => {
                                      const el = e.currentTarget;
                                      setDims(b.key, el.naturalWidth, el.naturalHeight);
                                    }}
                                    className="block h-[165px] w-full object-cover"
                                  />
                                </div>
                                <div className="muted small">
                                  {dims ? `Image pixels: ${dims.w}×${dims.h}` : "Image pixels: —"}{" "}
                                  <span className="muted small ml-2">Recommended: 933×495 (~1.89:1)</span>
                                </div>
                              </div>
                            </div>

                            <div className="w-full lg:w-[311px]">
                              <div className="grid gap-2.5">
                                <UploadBox slotKey={b.key} disabled={uploadingSlot === b.key} size={size} />
                                <button
                                  type="button"
                                  className="btn btn-accent w-full"
                                  disabled={!pending || uploadingSlot === b.key}
                                  onClick={() => {
                                    if (pending) onUploadSlot(b.key, pending);
                                  }}
                                >
                                  {uploadingSlot === b.key ? "Updating…" : "Update"}
                                </button>
                              </div>
                            </div>
                          </div>
                        );
                      })}
                    </div>
                  </div>
                );
              }

              if (isWindowHeader) {
                const windowFallback = defaultHomeownerHeroHeader;
                const windowPreview = currentUrl || windowFallback;
                const windowDims = imageDims?.[slot.key] ?? null;
                return (
                  <div key={slot.key} className="card">
                    <h3 className="m-0 mb-3 text-sm font-semibold text-[var(--admin-text)]">{slot.label}</h3>
                    <div className="grid gap-4 lg:grid-cols-[minmax(0,1fr)_311px] lg:items-start">
                      <div className="min-w-0">
                        <div className="grid gap-2">
                          <div className="overflow-hidden rounded-xl border border-[var(--admin-border)] bg-white/70">
                            <img
                              src={windowPreview}
                              alt=""
                              onLoad={(e) => {
                                const el = e.currentTarget;
                                setDims(slot.key, el.naturalWidth, el.naturalHeight);
                              }}
                              className="block h-[260px] w-full object-contain"
                            />
                          </div>
                          <div className="muted small">
                            {windowDims ? `Image pixels: ${windowDims.w}×${windowDims.h}` : "Image pixels: —"}{" "}
                            <span className="muted small ml-2">Recommended: 1125×858 (~1.31:1)</span>
                          </div>
                          {!currentUrl ? (
                            <div className="muted small">
                              Showing current Window Estimate default header (not uploaded yet).
                            </div>
                          ) : null}
                        </div>
                      </div>
                      <div className="w-full lg:w-[311px]">
                        <div className="grid gap-2.5">
                          <UploadBox slotKey={slot.key} disabled={uploadingSlot === slot.key} size={{ w: 311, h: 165 }} />
                          <button
                            type="button"
                            className="btn btn-accent w-full"
                            disabled={!pending || uploadingSlot === slot.key}
                            onClick={() => {
                              if (pending) onUploadSlot(slot.key, pending);
                            }}
                          >
                            {uploadingSlot === slot.key ? "Updating…" : "Update"}
                          </button>
                        </div>
                      </div>
                    </div>
                  </div>
                );
              }

              if (slot.key === "aluminum_panel_header_image") {
                const aluminumFallback = defaultHomeownerHeroHeader;
                const aluminumPreview = currentUrl || aluminumFallback;
                const aluminumDims = imageDims?.[slot.key] ?? null;
                return (
                  <div key={slot.key} className="card" style={{ padding: 14 }}>
                    <h3 style={{ margin: "0 0 10px", fontSize: 14 }}>{slot.label}</h3>
                    <div
                      style={{
                        display: "grid",
                        gridTemplateColumns: "1fr 311px",
                        gap: 12,
                        alignItems: "start",
                      }}
                    >
                      <div style={{ overflowX: "auto" }}>
                        <div style={{ display: "grid", gap: 8 }}>
                          <img
                            src={aluminumPreview}
                            alt=""
                            onLoad={(e) => {
                              const el = e.currentTarget;
                              setDims(slot.key, el.naturalWidth, el.naturalHeight);
                            }}
                            style={{
                              width: aluminumDims?.w ?? 375,
                              height: aluminumDims?.h ?? 369,
                              objectFit: "contain",
                              borderRadius: 12,
                              display: "block",
                              background: "rgba(255,255,255,0.7)",
                            }}
                          />
                          <div className="muted small">
                            {aluminumDims ? `Image pixels: ${aluminumDims.w}×${aluminumDims.h}` : "Image pixels: —"}{" "}
                            <span className="muted small" style={{ marginLeft: 8 }}>
                              Recommended: 1125×858 (~1.31:1)
                            </span>
                          </div>
                          {!currentUrl ? (
                            <div className="muted small">Showing current Aluminum Panel default header (not uploaded yet).</div>
                          ) : null}
                        </div>
                      </div>
                      <div style={{ display: "grid", gap: 10, justifyItems: "start", width: 311 }}>
                        <UploadBox
                          slotKey={slot.key}
                          disabled={uploadingSlot === slot.key}
                          size={{ w: 311, h: 165 }}
                        />
                        <button
                          type="button"
                          className="btn btn-accent"
                          style={{ width: 311 }}
                          disabled={!pending || uploadingSlot === slot.key}
                          onClick={() => {
                            if (pending) onUploadSlot(slot.key, pending);
                          }}
                        >
                          {uploadingSlot === slot.key ? "Updating…" : "Update"}
                        </button>
                      </div>
                    </div>
                  </div>
                );
              }

              return (
                <div key={slot.key} className="card" style={{ padding: 14 }}>
                  <h3 style={{ margin: "0 0 10px", fontSize: 14 }}>{slot.label}</h3>
                  {isHero ? (
                    <div style={{ display: "grid", gridTemplateColumns: "auto 1fr", gap: 12, alignItems: "start" }}>
                      <div style={{ overflowX: "auto" }}>
                        {previewUrl ? (
                          <div style={{ display: "grid", gap: 8 }}>
                            <img
                              src={previewUrl}
                              alt=""
                              onLoad={(e) => {
                                const el = e.currentTarget;
                                setDims(slot.key, el.naturalWidth, el.naturalHeight);
                              }}
                              style={{
                                width: 375,
                                height: 369,
                                objectFit: "cover",
                                borderRadius: 12,
                                display: "block",
                              }}
                            />
                            <div className="muted small">
                              {dims ? `Image pixels: ${dims.w}×${dims.h}` : "Image pixels: —"}{" "}
                              <span className="muted small" style={{ marginLeft: 8 }}>
                                Recommended: 1080×820 (or larger, same aspect)
                              </span>
                            </div>
                            {!currentUrl ? (
                              <div className="muted small">Showing current Home Owner app default image (not uploaded yet).</div>
                            ) : null}
                          </div>
                        ) : (
                          <div className="opt-drop" style={{ maxHeight: 220, cursor: "default" }}>
                            <div className="muted small" style={{ padding: 12 }}>
                              No image uploaded yet.
                            </div>
                          </div>
                        )}
                      </div>
                      <div style={{ width: 311 }}>
                        <div style={{ display: "grid", gap: 10, justifyItems: "start", width: 311 }}>
                          <UploadBox
                            slotKey={slot.key}
                            disabled={uploadingSlot === slot.key}
                            size={{ w: 311, h: 165 }}
                          />
                          <button
                            type="button"
                            className="btn btn-accent"
                            style={{ width: 311 }}
                            disabled={!pending || uploadingSlot === slot.key}
                            onClick={() => {
                              if (pending) onUploadSlot(slot.key, pending);
                            }}
                          >
                            {uploadingSlot === slot.key ? "Updating…" : "Update"}
                          </button>
                        </div>
                      </div>
                    </div>
                  ) : (
                    <div
                      style={{
                        display: "grid",
                        gridTemplateColumns: "1fr 311px",
                        gap: 12,
                        alignItems: "start",
                      }}
                    >
                      <div>
                        {currentUrl ? (
                          <div style={{ display: "grid", gap: 10 }}>
                            <img
                              src={currentUrl}
                              alt=""
                              onLoad={(e) => {
                                const el = e.currentTarget;
                                setDims(slot.key, el.naturalWidth, el.naturalHeight);
                              }}
                              style={{ width: "100%", maxHeight: 220, objectFit: "cover", borderRadius: 12 }}
                            />
                            <div className="muted small">
                              {dims ? `Current image size: ${dims.w}×${dims.h}` : "Current image size: —"}
                            </div>
                          </div>
                        ) : (
                          <div className="opt-drop" style={{ maxHeight: 220, cursor: "default" }}>
                            <div className="muted small" style={{ padding: 12 }}>
                              No image uploaded yet.
                            </div>
                          </div>
                        )}
                      </div>

                      <div style={{ display: "grid", gap: 10, justifyItems: "start", width: 311 }}>
                        <UploadBox
                          slotKey={slot.key}
                          disabled={uploadingSlot === slot.key}
                          size={{ w: 311, h: 165 }}
                        />
                        <button
                          type="button"
                          className="btn btn-accent"
                          style={{ width: 311 }}
                          disabled={!pendingFiles?.[slot.key] || uploadingSlot === slot.key}
                          onClick={() => {
                            const pending = pendingFiles?.[slot.key] ?? null;
                            if (pending) onUploadSlot(slot.key, pending);
                          }}
                        >
                          {uploadingSlot === slot.key ? "Updating…" : "Update"}
                        </button>
                      </div>
                    </div>
                  )}
                </div>
              );
            })}
          </div>
        </div>
      ) : null}
    </>
  );
}

export default GalleryPage;
