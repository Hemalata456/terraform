const http = require('http');
const pg = require('pg');

const client = new pg.Client({
  user: process.env.DB_USER || 'postgres',
  password: process.env.DB_PASSWORD || 'password123',
  host: process.env.DB_HOST || 'localhost',
  port: 5432,
  database: process.env.DB_NAME || 'tododb',
  ssl: {
    rejectUnauthorized: false
  }
});


client.connect((err) => {
  if (err) {
    console.error('DB Connection Error:', err);
  } else {
    console.log('Connected to PostgreSQL');

    client.query(`
      CREATE TABLE IF NOT EXISTS todos (
        id SERIAL PRIMARY KEY,
        task TEXT NOT NULL
      )
    `, (err) => {
      if (err) {
        console.error('Table Creation Error:', err);
      } else {
        console.log('Todos table ready');
      }
    });
  }
});


let todos = [];

const server = http.createServer((req, res) => {
  res.setHeader('Content-Type', 'application/json');

  if (req.method === 'GET' && req.url === '/todos') {
    client.query('SELECT * FROM todos', (err, result) => {
      if (err) {
        res.writeHead(500);
        res.end(JSON.stringify({ error: err.message }));
      } else {
        res.writeHead(200);
        res.end(JSON.stringify(result.rows));
      }
    });
  } else if (req.method === 'POST' && req.url === '/todos') {
    let body = '';
    req.on('data', chunk => body += chunk);
    req.on('end', () => {
      const { task } = JSON.parse(body);
      client.query('INSERT INTO todos (task) VALUES ($1) RETURNING *', [task], (err, result) => {
        if (err) {
          res.writeHead(500);
          res.end(JSON.stringify({ error: err.message }));
        } else {
          res.writeHead(201);
          res.end(JSON.stringify(result.rows[0]));
        }
      });
    });
  } else {
    res.writeHead(404);
    res.end('Not found');
  }
});

server.listen(3000, () => console.log('Server running on port 3000'));
