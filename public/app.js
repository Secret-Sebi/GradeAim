const screen = document.getElementById("screen");
const clickBox = document.getElementById("click-box");
const hint = document.getElementById("hint");

function textColorForBackground(hex) {
  const r = parseInt(hex.slice(1, 3), 16);
  const g = parseInt(hex.slice(3, 5), 16);
  const b = parseInt(hex.slice(5, 7), 16);
  const luminance = 0.299 * r + 0.587 * g + 0.114 * b;
  return luminance > 140 ? "#111111" : "#ffffff";
}

function applyColor(hex) {
  screen.style.backgroundColor = hex;
  hint.style.color = textColorForBackground(hex);
}

async function loadCurrentColor() {
  const response = await fetch("/api/current");
  const data = await response.json();
  applyColor(data.color);
}

clickBox.addEventListener("click", async () => {
  const response = await fetch("/api/click", { method: "POST" });
  const data = await response.json();
  applyColor(data.color);
  clickBox.innerHTML = 'CLICK AGAIN<br /><span class="text-xl font-semibold">for a new color</span>';
});

document.addEventListener("keydown", (event) => {
  if (event.key === "Escape") {
    document.body.innerHTML =
      '<div class="min-h-screen flex items-center justify-center bg-gray-900 text-white text-2xl font-semibold">App closed. Refresh to restart.</div>';
  }
});

loadCurrentColor();
