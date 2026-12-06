import {
  Counter,
  Gauge,
  Histogram,
  Registry,
  collectDefaultMetrics,
} from "prom-client";

export const register = new Registry();

register.setDefaultLabels({
  app: "telemedicine",
});

collectDefaultMetrics({
  register,
  prefix: "telemedicine_",
});

export const httpRequestsTotal = new Counter({
  name: "telemedicine_http_requests_total",
  help: "Total number of HTTP requests",
  labelNames: ["method", "route", "status"],
  registers: [register],
});

export const httpRequestDuration = new Histogram({
  name: "telemedicine_http_request_duration_seconds",
  help: "HTTP request duration in seconds",
  labelNames: ["method", "route", "status"],
  buckets: [0.05, 0.1, 0.25, 0.5, 1, 2.5, 5, 10],
  registers: [register],
});

export const httpRequestsInProgress = new Gauge({
  name: "telemedicine_http_requests_in_progress",
  help: "Number of HTTP requests currently being processed",
  labelNames: ["method", "route"],
  registers: [register],
});

type ApiHandler = (...args: any[]) => Response | Promise<Response>;

export function withMetrics<T extends ApiHandler>(
  method: string,
  route: string,
  handler: T,
): T {
  const wrapped = async (...args: Parameters<T>): Promise<Response> => {
    const labels = { method, route };
    const endTimer = httpRequestDuration.startTimer(labels);

    httpRequestsInProgress.inc(labels);

    let status = "500";

    try {
      const response = await handler(...args);
      status = String(response.status);

      return response;
    } finally {
      httpRequestsTotal.inc({ ...labels, status });
      endTimer({ status });
      httpRequestsInProgress.dec(labels);
    }
  };

  return wrapped as T;
}
