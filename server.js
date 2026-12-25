const express = require("express");
const path = require("path");
const Database = require("better-sqlite3");

const app = express();
const PORT = process.env.PORT || 3000;
const db = new Database(path.join(__dirname, "colors.db"));

db.exec(`
  CREATE TABLE IF NOT EXISTS colors (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL,
    hex TEXT NOT NULL UNIQUE
  );

  CREATE TABLE IF NOT EXISTS clicks (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    color_hex TEXT NOT NULL,
    clicked_at TEXT NOT NULL DEFAULT (datetime('now'))
  );
`);

const defaultColors = [
  { name: "blue", hex: "#0000ff" },
  { name: "red", hex: "#ff0000" },
  { name: "green", hex: "#00cc44" },
  { name: "yellow", hex: "#ffcc00" },
];

const insertColor = db.prepare(
  "INSERT OR IGNORE INTO colors (name, hex) VALUES (?, ?)"
);

for (const color of defaultColors) {
  insertColor.run(color.name, color.hex);
}

const getColors = db.prepare("SELECT name, hex FROM colors ORDER BY id");
const getLastClick = db.prepare(
  "SELECT color_hex FROM clicks ORDER BY id DESC LIMIT 1"
);
const insertClick = db.prepare(
  "INSERT INTO clicks (color_hex) VALUES (?)"
);

app.use(express.json());
app.use(express.static(path.join(__dirname, "public")));

app.get("/api/colors", (_req, res) => {
  res.json(getColors.all());
});

app.get("/api/current", (_req, res) => {
  const lastClick = getLastClick.get();
  const colors = getColors.all();
  const startColor = colors.find((color) => color.name === "blue")?.hex || "#0000ff";

  res.json({
    color: lastClick?.color_hex || startColor,
  });
});

app.post("/api/click", (_req, res) => {
  const colors = getColors.all();
  const lastClick = getLastClick.get();
  const currentColor = lastClick?.color_hex || colors.find((c) => c.name === "blue")?.hex;

  const options = colors.map((color) => color.hex).filter((hex) => hex !== currentColor);
  const nextColor = options[Math.floor(Math.random() * options.length)];

  insertClick.run(nextColor);

  res.json({ color: nextColor });
});

app.listen(PORT, () => {
  console.log(`Color Click running at http://localhost:${PORT}`);
});
