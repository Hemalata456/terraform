const http = require('http');

let todos = [];

const server = http.createServer((req, res) => {
  res.setHeader('Content-Type', 'application/json');

  if (req.method === 'GET' && req.url === '/todos') {
    res.writeHead(200);
    res.end(JSON.stringify(todos));
  } else if (req.method === 'POST' && req.url === '/todos') {
    let body = '';
    req.on('data', chunk => body += chunk);
    req.on('end', () => {
      const todo = JSON.parse(body);
      todos.push(todo);
      res.writeHead(201);
      res.end(JSON.stringify(todos));
    });
  } else {
    res.writeHead(404);
    res.end('NOT FOUND');
  }
});

server.listen(3000, () => console.log('Server running on port 3000'));
