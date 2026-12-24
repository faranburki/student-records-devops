import client from "prom-client";

export function createMetrics() {
  const register = new client.Registry();
  client.collectDefaultMetrics({ register });

  const requests = new client.Counter({
    name: "http_requests_total",
    help: "Number of HTTP requests",
    labelNames: ["method", "route", "status"],
    registers: [register],
  });

  const duration = new client.Histogram({
    name: "http_request_duration_seconds",
    help: "HTTP response time in seconds",
    labelNames: ["method", "route"],
    buckets: [0.001, 0.0025, 0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1, 2.5],
    registers: [register],
  });

  function middleware(req, res, next) {
    const stop = duration.startTimer();
    res.on("finish", () => {
      // Use the route pattern, not the raw URL, so /students/1 and /students/2 share one series.
      const route = req.route?.path ?? "unknown";
      requests.inc({ method: req.method, route, status: res.statusCode });
      stop({ method: req.method, route });
    });
    next();
  }

  return { register, middleware };
}
