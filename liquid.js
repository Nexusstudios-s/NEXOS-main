/* NexOs: capa liquid glass. Independiente de script.js; si la quitas, la web sigue funcionando. */
(() => {
  "use strict";
  const reduce = matchMedia("(prefers-reduced-motion: reduce)").matches;
  const canHover = matchMedia("(hover: hover) and (pointer: fine)").matches;
  const $ = (s, r = document) => r.querySelector(s);
  const $$ = (s, r = document) => [...r.querySelectorAll(s)];

  /* Barra superior: más opaca al hacer scroll */
  const topbar = $(".topbar");
  const onScroll = () => topbar && topbar.classList.toggle("scrolled", scrollY > 16);
  addEventListener("scroll", onScroll, { passive: true });
  onScroll();

  /* Orden de aparición del hero */
  $$(".hero-copy > *").forEach((el, i) => el.style.setProperty("--i", i));

  /* Luz del cristal que sigue al cursor */
  if (canHover && !reduce) {
    const GLASS = ".card, .mock-window, .script-box, .docs-shell, .tree-card, .cta, .stats, .module-card, .search-field";
    let raf = 0, last = null, x = 0, y = 0;
    document.addEventListener("pointermove", e => {
      x = e.clientX; y = e.clientY;
      const el = e.target.closest && e.target.closest(GLASS);
      last = el;
      if (!el || raf) return;
      raf = requestAnimationFrame(() => {
        raf = 0;
        if (!last) return;
        const r = last.getBoundingClientRect();
        last.style.setProperty("--mx", (x - r.left) + "px");
        last.style.setProperty("--my", (y - r.top) + "px");
      });
    }, { passive: true });
  }

  /* Inclinación suave de la ventana del hero */
  const visual = $(".hero-visual"), mock = $(".mock-window");
  if (visual && mock && canHover && !reduce) {
    visual.addEventListener("pointermove", e => {
      const r = visual.getBoundingClientRect();
      const px = (e.clientX - r.left) / r.width - .5;
      const py = (e.clientY - r.top) / r.height - .5;
      mock.classList.add("tilting");
      mock.style.setProperty("--ry", (px * 7).toFixed(2) + "deg");
      mock.style.setProperty("--rx", (-py * 6).toFixed(2) + "deg");
    });
    visual.addEventListener("pointerleave", () => {
      mock.classList.remove("tilting");
      mock.style.removeProperty("--ry");
      mock.style.removeProperty("--rx");
    });
  }

  /* Revelado con blur al hacer scroll */
  const GROUPS = [
    ".section-head", ".stats", ".feature-grid > *", ".script-box", ".docs-shell",
    ".category-tabs", ".architecture-grid > .tree-card", ".core-cards > *",
    ".partners-grid > *", ".cta"
  ];
  if ("IntersectionObserver" in window && !reduce) {
    const io = new IntersectionObserver(entries => entries.forEach(en => {
      if (!en.isIntersecting) return;
      en.target.classList.add("in");
      io.unobserve(en.target);
    }), { threshold: 0.12, rootMargin: "0px 0px -6% 0px" });
    GROUPS.forEach(sel => $$(sel).forEach(el => {
      const sibs = el.parentElement ? [...el.parentElement.children] : [];
      el.style.setProperty("--i", Math.min(sibs.indexOf(el), 5));
      el.classList.add("lq-reveal");
      io.observe(el);
    }));
    document.addEventListener("transitionend", e => {
      if (e.propertyName === "opacity" && e.target.classList.contains("lq-reveal")) e.target.classList.add("settled");
    });
  }

  /* Catálogo: las tarjetas entran escalonadas al cambiar de categoría o buscar */
  const dir = $("#moduleDirectory");
  if (dir) {
    const stagger = () => [...dir.children].forEach((c, i) => c.style.setProperty("--n", Math.min(i, 20)));
    new MutationObserver(stagger).observe(dir, { childList: true });
    stagger();
  }
})();
