import { beforeEach, describe, expect, jest, test } from "@jest/globals";

jest.mock("../utils/redis", () => ({
  incrementRateLimit: jest.fn(),
}));

import { incrementRateLimit } from "../utils/redis";
import { rateLimiter, strictRateLimiter } from "./rateLimit";

const mockedIncrementRateLimit = jest.mocked(incrementRateLimit);

function buildResponse() {
  const response = {} as {
    statusCode?: number;
    payload?: unknown;
    status: ReturnType<typeof jest.fn>;
    json: ReturnType<typeof jest.fn>;
    set: ReturnType<typeof jest.fn>;
  };

  response.status = jest.fn((code: number) => {
    response.statusCode = code;
    return response;
  });
  response.json = jest.fn((payload: unknown) => {
    response.payload = payload;
    return response;
  });
  response.set = jest.fn(() => response);
  return response;
}

describe("monitoring rate limits", () => {
  beforeEach(() => {
    mockedIncrementRateLimit.mockReset();
    mockedIncrementRateLimit.mockResolvedValue({
      count: 0,
      remaining: 10,
      resetAt: Date.now() + 60_000,
      available: false,
    });
  });

  test("denies sensitive operations when distributed rate limiting is unavailable", async () => {
    const request = {
      headers: { "x-device-id": "dashboard-login-test" },
      ip: "127.0.0.1",
    };
    const response = buildResponse();
    const next = jest.fn();

    await strictRateLimiter(request as never, response as never, next);

    expect(response.status).toHaveBeenCalledWith(503);
    expect(next).not.toHaveBeenCalled();
  });

  test("uses the bounded local fallback for ingestion availability", async () => {
    const request = {
      headers: {},
      ip: "127.0.0.2",
      originalUrl: "/api/v1/errors/report",
      path: "/v1/errors/report",
    };
    const response = buildResponse();
    const next = jest.fn();

    await rateLimiter(request as never, response as never, next);

    expect(next).toHaveBeenCalledTimes(1);
    expect(response.status).not.toHaveBeenCalled();
  });
});
