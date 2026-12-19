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

function renderModules() {
  const term = search.value.trim().toLowerCase();
  const filtered = modules.filter(([name, category]) =>
    (activeCategory === "all" || category === activeCategory) &&
    name.toLowerCase().includes(term)
  );
  if (!filtered.length) {
    directory.innerHTML = '<div class="empty-state">No encontramos módulos con esa búsqueda.</div>';
    return;
  }
  directory.innerHTML = filtered.map(([name, category], index) => `
    <article class="module-card">
      <div class="module-card-icon">${category === "Combat" ? "⌖" : category === "Movement" ? "↗" : category === "Render" ? "◉" : category === "World" ? "◇" : category === "Player" ? "◎" : "≡"}</div>
      <div class="module-card-text"><b>${name}</b><span>${category.toUpperCase()}</span></div>
      <i class="module-card-toggle"></i>
    </article>
  `).join("");
}

categoryButtons.forEach(button => button.addEventListener("click", () => {
  categoryButtons.forEach(item => item.classList.remove("active"));
  button.classList.add("active");
  activeCategory = button.dataset.category;
  renderModules();
}));
search.addEventListener("input", renderModules);
renderModules();

document.querySelectorAll(".copy-button").forEach(button => {
  button.addEventListener("click", async () => {
    const code = document.getElementById(button.dataset.copy);
    const text = code.innerText;
    try {
      await navigator.clipboard.writeText(text);
      button.textContent = "COPIADO";
      setTimeout(() => button.textContent = "COPIAR", 1600);
    } catch {
      button.textContent = "ERROR";
    }
  });
});

document.getElementById("menuButton").addEventListener("click", event => {
  const links = document.getElementById("navLinks");
  const open = links.classList.toggle("open");
  event.currentTarget.setAttribute("aria-expanded", open ? "true" : "false");
});
document.querySelectorAll(".nav-links a").forEach(link => link.addEventListener("click", () => {
  document.getElementById("navLinks").classList.remove("open");
}));

document.addEventListener("keydown", event => {
  if ((event.metaKey || event.ctrlKey) && event.key.toLowerCase() === "k") {
    event.preventDefault();
    search.focus();
    document.getElementById("modules").scrollIntoView({behavior:"smooth"});
  }
});

const revealObserver = new IntersectionObserver(entries => {
  entries.forEach(entry => {
    if (entry.isIntersecting) {
      entry.target.classList.add("visible");
      revealObserver.unobserve(entry.target);
    }
  });
}, { threshold: 0.12 });
document.querySelectorAll(".reveal").forEach(element => revealObserver.observe(element));

const sections = [...document.querySelectorAll("main section[id]")];
const navLinks = [...document.querySelectorAll(".nav-links a")];
const sectionObserver = new IntersectionObserver(entries => {
  entries.forEach(entry => {
    if (entry.isIntersecting) {
      navLinks.forEach(link => link.classList.toggle("active", link.getAttribute("href") === "#" + entry.target.id));
    }
  });
}, { rootMargin: "-35% 0px -55%", threshold: 0 });
sections.forEach(section => sectionObserver.observe(section));
