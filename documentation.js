const menuButton = document.getElementById("menuButton");
const navLinks = document.getElementById("navLinks");

menuButton.addEventListener("click", () => {
  const isOpen = navLinks.classList.toggle("open");
  menuButton.setAttribute("aria-expanded", isOpen ? "true" : "false");
});

navLinks.querySelectorAll('a[href^="#"]').forEach(link => {
  link.addEventListener("click", () => navLinks.classList.remove("open"));
});

const sectionLinks = [...document.querySelectorAll(".docs-sidebar a")];
const sections = sectionLinks
  .map(link => document.querySelector(link.getAttribute("href")))
  .filter(Boolean);

const observer = new IntersectionObserver(entries => {
  entries.forEach(entry => {
    if (!entry.isIntersecting) return;
    sectionLinks.forEach(link => {
      link.classList.toggle("current", link.getAttribute("href") === `#${entry.target.id}`);
    });
  });
}, { rootMargin: "-25% 0px -65%" });

sections.forEach(section => observer.observe(section));
