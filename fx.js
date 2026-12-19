/* NexOs — capa de efectos (liquid glass + animaciones).
   Es independiente de script.js / documentation.js: si lo quitas, la web sigue funcionando. */
(() => {
  "use strict";

  const reduce = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  const canHover = window.matchMedia("(hover: hover) and (pointer: fine)").matches;
  const $ = (s, r = document) => r.querySelector(s);
  const $$ = (s, r = document) => [...r.querySelectorAll(s)];
  const lerp = (a, b, t) => a + (b - a) * t;

  /* ---------- Capas de fondo (se inyectan, no hace falta tocar el HTML) ---------- */
  const body = document.body;
  const aurora = document.createElement("div");
  aurora.className = "fx-aurora";
  aurora.innerHTML = '<i class="fx-blob b1"></i><i class="fx-blob b2"></i><i class="fx-blob b3"></i><i class="fx-blob b4"></i><div class="fx-dots"></div>';
  const noise = document.createElement("div");
  noise.className = "fx-noise";
  const progress = document.createElement("div");
  progress.className = "fx-progress";
  const cursor = document.createElement("div");
  cursor.className = "fx-cursor";
  body.prepend(aurora);
  body.append(noise, progress, cursor);

  /* ---------- Scroll: barra de progreso + topbar compacta + parallax suave ---------- */
  const topbar = $(".topbar");
  let scrollTicking = false;
  function onScroll() {
    const y = window.scrollY;
    const max = document.documentElement.scrollHeight - window.innerHeight;
    progress.style.transform = `scaleX(${max > 0 ? Math.min(y / max, 1) : 0})`;
    if (topbar) topbar.classList.toggle("scrolled", y > 24);
    if (!reduce) aurora.style.transform = `translate3d(0, ${y * -0.06}px, 0)`;
    scrollTicking = false;
  }
  window.addEventListener("scroll", () => {
    if (!scrollTicking) { scrollTicking = true; requestAnimationFrame(onScroll); }
  }, { passive: true });
  onScroll();

  /* ---------- Cursor glow (suavizado) ---------- */
  if (canHover && !reduce) {
    let tx = innerWidth / 2, ty = innerHeight / 3, cx = tx, cy = ty;
    window.addEventListener("pointermove", e => { tx = e.clientX; ty = e.clientY; cursor.classList.add("on"); }, { passive: true });
    document.addEventListener("pointerleave", () => cursor.classList.remove("on"));
    (function loop() {
      cx = lerp(cx, tx, 0.1); cy = lerp(cy, ty, 0.1);
      cursor.style.transform = `translate3d(${cx}px, ${cy}px, 0)`;
      requestAnimationFrame(loop);
    })();
  }

  /* ---------- Spotlight de cristal: la luz sigue al mouse dentro de cada tarjeta ---------- */
  const GLASS = ".mock-window, .floating-card, .feature-card, .docs-shell, .tree-card, .core-cards article, .cta-section, .stats-strip, .docs-hero-card, .file-tree, .resource-list, .code-block, .responsibility-grid article, .category-doc-grid article, .info-callout, .warning-callout, .notice, .sidebar-note, .module-card, .category-tabs button, .search";
  if (canHover && !reduce) {
    let lastEl = null, px = 0, py = 0, spotTicking = false;
    document.addEventListener("pointermove", e => {
      px = e.clientX; py = e.clientY;
      const el = e.target.closest && e.target.closest(GLASS);
      if (lastEl && lastEl !== el) { lastEl.style.removeProperty("--mx"); lastEl.style.removeProperty("--my"); }
      lastEl = el;
      if (!el || spotTicking) return;
      spotTicking = true;
      requestAnimationFrame(() => {
        const r = el.getBoundingClientRect();
        el.style.setProperty("--mx", `${px - r.left}px`);
        el.style.setProperty("--my", `${py - r.top}px`);
        spotTicking = false;
      });
    }, { passive: true });
  }

  /* ---------- Tilt 3D de la ventana del hero ---------- */
  const heroVisual = $(".hero-visual");
  const mock = $(".mock-window");
  if (heroVisual && mock && canHover && !reduce) {
    heroVisual.addEventListener("pointermove", e => {
      const r = heroVisual.getBoundingClientRect();
      const x = (e.clientX - r.left) / r.width - 0.5;
      const y = (e.clientY - r.top) / r.height - 0.5;
      mock.classList.add("tilting");
      mock.style.setProperty("--ry", `${(-4 + x * 14).toFixed(2)}deg`);
      mock.style.setProperty("--rx", `${(1 - y * 12).toFixed(2)}deg`);
    });
    heroVisual.addEventListener("pointerleave", () => {
      mock.classList.remove("tilting");
      mock.style.removeProperty("--ry");
      mock.style.removeProperty("--rx");
    });
  }

  /* ---------- Botones magnéticos ---------- */
  if (canHover && !reduce) {
    $$(".primary-button, .nav-cta, .secondary-button").forEach(btn => {
      btn.classList.add("fx-magnet");
      btn.addEventListener("pointermove", e => {
        const r = btn.getBoundingClientRect();
        const x = (e.clientX - (r.left + r.width / 2)) * 0.22;
        const y = (e.clientY - (r.top + r.height / 2)) * 0.32;
        btn.style.transform = `translate(${x}px, ${y}px)`;
      });
      btn.addEventListener("pointerleave", () => { btn.style.transform = ""; });
    });
  }

  /* ---------- Stagger de aparición ---------- */
  const STAGGER = [".feature-grid > *", ".stats-strip > div", ".core-cards > *", ".doc-steps > *"];
  STAGGER.forEach(sel => $$(sel).forEach((el, i) => el.style.setProperty("--i", i)));

  // Tras terminar la entrada, quita el delay para que el hover responda al instante
  document.addEventListener("transitionend", e => {
    if (e.propertyName === "opacity" && e.target.classList && e.target.classList.contains("visible")) {
      e.target.classList.add("fx-settled");
    }
  });

  // Elementos de la página de documentación (que no usan .reveal)
  const DOC_TARGETS = ".docs-hero-copy, .docs-hero-card, .docs-sidebar, .doc-section, .responsibility-grid article, .category-doc-grid article, .step-list article, .resource-list a, .info-callout, .warning-callout, .file-tree";
  const preEls = reduce ? [] : $$(DOC_TARGETS).filter(el => !el.classList.contains("reveal"));
  preEls.forEach((el, idx) => {
    const sib = el.parentElement ? [...el.parentElement.children].indexOf(el) : 0;
    el.style.setProperty("--i", Math.min(sib, 6));
    el.classList.add("fx-pre");
  });
  if (preEls.length) {
    const io = new IntersectionObserver(entries => entries.forEach(en => {
      if (en.isIntersecting) { en.target.classList.add("fx-in"); io.unobserve(en.target); }
    }), { threshold: 0.08, rootMargin: "0px 0px -6% 0px" });
    preEls.forEach(el => io.observe(el));
  }

  /* ---------- Módulos: stagger al re-renderizar el catálogo ---------- */
  const dir = $("#moduleDirectory");
  if (dir) {
    const stagger = () => [...dir.children].forEach((c, i) => c.style.setProperty("--i", Math.min(i, 28)));
    new MutationObserver(stagger).observe(dir, { childList: true });
    stagger();
  }

  /* ---------- Contadores animados ---------- */
  const counters = $$(".stats-strip strong, .snapshot-row b").filter(el => /^\d+\+?$/.test(el.textContent.trim()));
  if (counters.length) {
    const run = el => {
      const raw = el.textContent.trim();
      const target = parseInt(raw, 10), plus = raw.endsWith("+");
      if (reduce) return;
      const t0 = performance.now(), dur = 1400;
      (function tick(now) {
        const p = Math.min((now - t0) / dur, 1);
        const eased = 1 - Math.pow(1 - p, 4);
        el.textContent = Math.round(target * eased) + (plus ? "+" : "");
        if (p < 1) requestAnimationFrame(tick);
      })(t0);
    };
    const cio = new IntersectionObserver(entries => entries.forEach(en => {
      if (en.isIntersecting) { run(en.target); cio.unobserve(en.target); }
    }), { threshold: 0.6 });
    counters.forEach(el => cio.observe(el));
  }

  /* ---------- Partículas del hero (ligeras, se pausan fuera de pantalla) ---------- */
  const hero = $(".hero");
  if (hero && !reduce && innerWidth > 680) {
    const cv = document.createElement("canvas");
    cv.className = "fx-particles";
    hero.prepend(cv);
    const ctx = cv.getContext("2d");
    let W = 0, H = 0, dpr = Math.min(devicePixelRatio || 1, 2), pts = [], visible = true, mx = -999, my = -999;
    const resize = () => {
      W = hero.clientWidth; H = hero.clientHeight;
      cv.width = W * dpr; cv.height = H * dpr;
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
      const n = Math.round(Math.min(70, (W * H) / 16000));
      pts = Array.from({ length: n }, () => ({
        x: Math.random() * W, y: Math.random() * H,
        vx: (Math.random() - 0.5) * 0.28, vy: (Math.random() - 0.5) * 0.28,
        r: Math.random() * 1.6 + 0.4, h: Math.random() < 0.6 ? 270 : 190
      }));
    };
    resize();
    window.addEventListener("resize", resize);
    hero.addEventListener("pointermove", e => { const r = hero.getBoundingClientRect(); mx = e.clientX - r.left; my = e.clientY - r.top; });
    hero.addEventListener("pointerleave", () => { mx = my = -999; });
    new IntersectionObserver(([en]) => { visible = en.isIntersecting; if (visible) frame(); }).observe(hero);
    function frame() {
      if (!visible) return;
      ctx.clearRect(0, 0, W, H);
      for (let i = 0; i < pts.length; i++) {
        const p = pts[i];
        p.x += p.vx; p.y += p.vy;
        if (p.x < 0 || p.x > W) p.vx *= -1;
        if (p.y < 0 || p.y > H) p.vy *= -1;
        const dx = p.x - mx, dy = p.y - my, d2 = dx * dx + dy * dy;
        if (d2 < 14000) { const f = (1 - d2 / 14000) * 0.9; p.x += dx * 0.02 * f * 6; p.y += dy * 0.02 * f * 6; }
        ctx.beginPath();
        ctx.fillStyle = `hsla(${p.h},90%,75%,.75)`;
        ctx.arc(p.x, p.y, p.r, 0, 6.2832);
        ctx.fill();
        for (let j = i + 1; j < pts.length; j++) {
          const q = pts[j], ex = p.x - q.x, ey = p.y - q.y, d = ex * ex + ey * ey;
          if (d < 9000) {
            ctx.strokeStyle = `hsla(${p.h},90%,78%,${(1 - d / 9000) * 0.22})`;
            ctx.lineWidth = 0.7;
            ctx.beginPath(); ctx.moveTo(p.x, p.y); ctx.lineTo(q.x, q.y); ctx.stroke();
          }
        }
      }
      requestAnimationFrame(frame);
    }
    frame();
  }
})();
