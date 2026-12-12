const express = require("express");

const app = express();

app.get("/", (req, res) => {
    res.json({
        project: "DevOpsForge",
        message: "Welcome to DevOpsForge!",
        status: "Running",
        version: "2.0"
    });
});

app.get("/health", (req, res) => {
    res.status(200).json({
        status: "Healthy"
    });
});

const PORT = process.env.PORT || 3000;

app.listen(PORT, () => {
    console.log(`Server running on port ${PORT}`);
});
