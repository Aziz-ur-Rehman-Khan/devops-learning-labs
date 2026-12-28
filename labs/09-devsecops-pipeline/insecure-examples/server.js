// DELIBERATELY INSECURE: used by scan-examples.sh to show what the scanners catch.
const { exec } = require('child_process');
const express = require('express');
const app = express();

app.get('/ping', (req, res) => {
  // Command injection: user input goes straight into a shell
  exec('ping -c 1 ' + req.query.host, (err, out) => res.send(out));
});

app.get('/user', (req, res) => {
  // SQL injection: string concatenation instead of parameters
  const sql = "SELECT * FROM users WHERE name = '" + req.query.name + "'";
  res.send(sql);
});

app.listen(3000);
