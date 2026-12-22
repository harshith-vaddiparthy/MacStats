const controls = document.querySelector('[aria-label="Preview appearance"]');
const buttons = controls.querySelectorAll("button");
const darkPanel = document.querySelector("picture source");
const system = window.matchMedia("(prefers-color-scheme: dark)");

function selectMode(dark) {
  const mode = dark ? "dark" : "light";
  for (const button of buttons) {
    button.setAttribute("aria-pressed", String(button.dataset.mode === mode));
  }
}

function followSystem() {
  selectMode(system.matches);
}

for (const button of buttons) {
  button.addEventListener("click", () => {
    system.removeEventListener("change", followSystem);
    const dark = button.dataset.mode === "dark";
    darkPanel.media = dark ? "all" : "not all";
    selectMode(dark);
  });
}

system.addEventListener("change", followSystem);
followSystem();
controls.hidden = false;
