const modules = [
  ["Aimbot","Combat"],["Aimlock","Combat"],["Annoy Player","Combat"],["Anti Knockback","Combat"],
  ["Autoplay Bot","Combat"],["Auto Clicker","Combat"],  ["Fling All","Combat"],["Fling Player","Combat"],["Walk Fling","Combat"],
  ["God Mode","Combat"],["Kill Aura","Combat"],["No Recoil","Combat"],["Silent Aim","Combat"],["Triggerbot","Combat"],
  ["Anti AFK","Player"],["Anti Trip","Player"],["Auto Rejoin","Player"],["Custom Idle Animation","Player"],
  ["Fakeout","Player"],["Force Shift Lock","Player"],["Give BTools","Player"],["Hat Drop","Player"],
  ["Instant Respawn","Player"],["Nametag Customizer","Player"],["Nil Character","Player"],["Player Checker","Player"],
  ["Click Delete","Player"],["Click Teleport","Player"],
  ["Player Logs","Player"],["Reset Character","Player"],["Return By Death","Player"],["Spectate Freecam","Player"],
  ["UI Name Spoof","Player"],["Unlock Max Zoom","Player"],["Air Swim","Movement"],["Air Walk Platform","Movement"],
  ["Anti Anchor","Movement"],["Anti Sit","Movement"],["Auto Bunnyhop","Movement"],["Auto Walk to Mouse","Movement"],
  ["Backpack Carry","Movement"],["Blink Teleport","Movement"],["Climb","Movement"],["Dash","Movement"],
  ["Drift","Movement"],["Flashback Rewind","Movement"],["Float Mode","Movement"],["Fly Bypass","Movement"],
  ["Fly Mode","Movement"],["Ghost State Mode","Movement"],["Gravity Modifier","Movement"],["Head Sit","Movement"],
  ["Infinite Jump","Movement"],["Jump Hack Strength","Movement"],["No Clip Passes","Movement"],["Player Spin","Movement"],
  ["Shoulder Sit","Movement"],["Sky Push","Movement"],["Speed Modification","Movement"],["Sprint Speed Boost","Movement"],
  ["Tall Animations","Movement"],["Ultra Instinct","Movement"],["Wall Run","Movement"],["Wall Walk","Movement"],["Water Walk","Movement"],
  ["Audio Visualizer","Render"],["Chams","Render"],["Clear Vision","Render"],["Distance Based ESP","Render"],
  ["ESP Box Outlines","Render"],["ESP Preview","Render"],["ESP Tracer Lines","Render"],["Field of View","Render"],
  ["Full Bright Mode","Render"],["Heads Up Overheads","Render"],["Lag Reducer","Render"],["Line of Sight","Render"],
  ["Map X-Ray","Render"],["Minimap","Render"],["Network User Tags","Render"],["No 3D Rendering","Render"],
  ["No Fog","Render"],["NPC ESP","Render"],["Optifine Zoom","Render"],["Out of View Indicators","Render"],
  ["Paper Doll HUD","Render"],["Radar","Render"],["Show Distance Text","Render"],["Show Health Text","Render"],
  ["Show Player Names","Render"],["Skeleton ESP","Render"],["Skip Teammates","Render"],["Skybox Changer","Render"],
  ["Time of Day Cycle","Render"],["Ultra Shaders","Render"],["Viewport ESP","Render"],
  ["Anti Fling System","World"],["Anti Void Net","World"],["Auto Jump Edges","World"],["Auto Trigger Prompts","World"],
  ["Blackhole","World"],["Destroy Killbricks","World"],["Destroy Seats","World"],["Fire All Prompts","World"],
  ["Fire CD Detectors","World"],["Fire Touch Interests","World"],["Instant Prompts","World"],["Place Checkpoints","World"],
  ["Save Current Location","World"],["Tool Magnet","World"],["Warp to Saved Location","World"],
  ["Adonis Bypass","Misc"],["Chat Edit","Misc"],["Chat Logger","Misc"],["Console Log Viewer","Misc"],
  ["External Scripts Hub","Misc"],["Favorites Manager","Misc"],["Fun","Misc"],["Hide Loading Screen","Misc"],
  ["Mobile Floating Binds","Misc"],["Music Player","Misc"],["Network Chat Hub","Misc"],["Online Friends","Misc"],
  ["Roblox Version","Misc"],["Save Game","Misc"],["Server Controls","Misc"],["Settings Keybinds","Misc"],
  ["UNC Compliance Audits","Misc"],["VC Booster","Misc"]
];

const directory = document.getElementById("moduleDirectory");
const search = document.getElementById("moduleSearch");
const categoryButtons = [...document.querySelectorAll(".category-tabs button")];
let activeCategory = "all";

const moreButton = document.getElementById("moreModules");
const moreWrap = document.getElementById("moreWrap");
const PREVIEW_LIMIT = 20;
let expanded = false;

function renderModules() {
  const term = search.value.trim().toLowerCase();
  const filtered = modules.filter(([name, category]) =>
    (activeCategory === "all" || category === activeCategory) &&
    name.toLowerCase().includes(term)
  );
  if (!filtered.length) {
    directory.innerHTML = '<div class="empty-state">No hay módulos con esa búsqueda. Prueba con otro nombre o cambia de categoría.</div>';
    moreWrap.hidden = true;
    return;
  }
  const collapsed = activeCategory === "all" && !term && !expanded;
  const visible = collapsed ? filtered.slice(0, PREVIEW_LIMIT) : filtered;
  directory.innerHTML = visible.map(([name, category]) => `
    <article class="module-card">
      <b>${name}</b>
      <span>${category}</span>
    </article>
  `).join("");
  moreWrap.hidden = !collapsed;
  moreButton.textContent = `Mostrar los ${filtered.length} módulos`;
}

moreButton.addEventListener("click", () => { expanded = true; renderModules(); });

categoryButtons.forEach(button => button.addEventListener("click", () => {
  categoryButtons.forEach(item => {
    item.classList.remove("active");
    item.setAttribute("aria-selected", "false");
  });
  button.classList.add("active");
  button.setAttribute("aria-selected", "true");
  activeCategory = button.dataset.category;
  renderModules();
}));
search.addEventListener("input", renderModules);
renderModules();

document.querySelectorAll(".copy-button").forEach(button => {
  const label = button.querySelector("span");
  button.addEventListener("click", async () => {
    const text = document.getElementById(button.dataset.copy).innerText.trim();
    let ok = false;
    try {
      await navigator.clipboard.writeText(text);
      ok = true;
    } catch {
      const area = document.createElement("textarea");
      area.value = text;
      area.setAttribute("readonly", "");
      area.style.cssText = "position:fixed;opacity:0;top:0;left:0";
      document.body.appendChild(area);
      area.select();
      try { ok = document.execCommand("copy"); } catch { ok = false; }
      area.remove();
    }
    label.textContent = ok ? "Copiado" : "No se pudo copiar";
    button.classList.toggle("done", ok);
    setTimeout(() => { label.textContent = "Copiar"; button.classList.remove("done"); }, 1800);
  });
});

const menuButton = document.getElementById("menuButton");
const navMenu = document.getElementById("navLinks");
menuButton.addEventListener("click", () => {
  const open = navMenu.classList.toggle("open");
  menuButton.setAttribute("aria-expanded", open ? "true" : "false");
});
navMenu.querySelectorAll("a").forEach(link => link.addEventListener("click", () => {
  navMenu.classList.remove("open");
  menuButton.setAttribute("aria-expanded", "false");
}));

document.addEventListener("keydown", event => {
  if ((event.metaKey || event.ctrlKey) && event.key.toLowerCase() === "k") {
    event.preventDefault();
    document.getElementById("modules").scrollIntoView({ behavior: "smooth" });
    search.focus({ preventScroll: true });
  }
});

const navAnchors = [...document.querySelectorAll(".nav-links a[href^='#']")];
const sectionObserver = new IntersectionObserver(entries => {
  entries.forEach(entry => {
    if (entry.isIntersecting) {
      navAnchors.forEach(link => link.classList.toggle("active", link.getAttribute("href") === "#" + entry.target.id));
    }
  });
}, { rootMargin: "-35% 0px -55%", threshold: 0 });
document.querySelectorAll("main section[id]").forEach(section => sectionObserver.observe(section));
