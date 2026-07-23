import { afterEach, beforeEach, describe, expect, jest, test } from '@jest/globals';
import { authMiddleware } from './auth';

function buildResponse() {
  const response = {} as {
    statusCode?: number;
    payload?: unknown;
    status: ReturnType<typeof jest.fn>;
    json: ReturnType<typeof jest.fn>;
  };

  response.status = jest.fn((code: number) => {
    response.statusCode = code;
    return response;
  });
  response.json = jest.fn((payload: unknown) => {
    response.payload = payload;
    return response;
  });

  return response;
}

describe('authMiddleware monitoring credentials', () => {
  const originalEnv = process.env;

  beforeEach(() => {
    process.env = {
      ...originalEnv,
      MONITORING_DASHBOARD_API_KEY: 'dashboard-secret',
      MONITORING_SDK_API_KEY: 'sdk-secret',
    };
  });

  afterEach(() => {
    process.env = originalEnv;
    jest.clearAllMocks();
  });

  test('accepts dashboard route only with configured dashboard token', async () => {
    const request = {
      headers: {
        authorization: 'Bearer dashboard-secret',
      },
      originalUrl: '/api/v1/dashboard/stats',
    };
    const response = buildResponse();
    const next = jest.fn();

    await authMiddleware(request as never, response as never, next);

    expect(next).toHaveBeenCalledTimes(1);
    expect(response.status).not.toHaveBeenCalled();
  });

  test('rejects removed dashboard recovery token', async () => {
    const request = {
      headers: {
        authorization:
          'Bearer dashboard-recovery-key-2026-06-27-rotate-immediately-f47c1e9b1a6241d89b9a',
      },
      originalUrl: '/api/v1/dashboard/stats',
    };
    const response = buildResponse();
    const next = jest.fn();

    await authMiddleware(request as never, response as never, next);

    expect(next).not.toHaveBeenCalled();
    expect(response.status).toHaveBeenCalledWith(401);
  });

  test('rejects SDK signatures with invalid length without throwing', async () => {
    const request = {
      headers: {
        authorization: 'Bearer sdk-secret',
        'x-device-id': 'device-1',
        'x-app-version': '1.0.0',
        'x-os-version': 'ios',
        'x-timestamp': String(Date.now()),
        'x-signature': 'short',
      },
      method: 'POST',
      body: { errors: [] },
      originalUrl: '/api/v1/errors/report-batch',
    };
    const response = buildResponse();
    const next = jest.fn();

    await authMiddleware(request as never, response as never, next);

    expect(next).not.toHaveBeenCalled();
    expect(response.status).toHaveBeenCalledWith(401);
    expect(response.json).toHaveBeenCalledWith({
      error: 'Unauthorized',
      message: 'Invalid request signature',
    });
  });
});
