require("./config/config");

const express = require("express");
const path = require("path");
const cookieParser = require("cookie-parser");
const bodyParser = require("body-parser");
const cors = require("cors");
const mongoose = require("mongoose");
const db = require("./db");
const metrics = require("./metrics");

const app = express();

//connection from db here
db.connect(app);

app.use(metrics.middleware);
app.use(cors());
app.use(bodyParser.json());
app.use(bodyParser.urlencoded({ extended: false }));
app.use(cookieParser());
app.use(express.static(path.join(__dirname, "public")));

// health endpoints used by Docker and Kubernetes
app.get("/healthz", (req, res) => res.json({ status: "ok" }));
app.get("/readyz", (req, res) => {
  const dbUp = mongoose.connection.readyState === 1;
  res.status(dbUp ? 200 : 503).json({ database: dbUp ? "up" : "down" });
});

app.get("/metrics", metrics.handler);

//  adding routes
require("./routes")(app);

const port = process.env.PORT || 3000;
const server = app.listen(port, () => {
  console.log("Server is up on port", port);
});

// stop cleanly when Docker or Kubernetes stops the container
process.on("SIGTERM", () => {
  console.log("SIGTERM received, shutting down");
  server.close(() => mongoose.disconnect().finally(() => process.exit(0)));
  setTimeout(() => process.exit(0), 5000).unref();
});

module.exports = app;
