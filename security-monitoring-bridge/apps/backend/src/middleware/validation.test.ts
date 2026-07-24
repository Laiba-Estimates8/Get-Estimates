import { describe, expect, jest, test } from '@jest/globals';
import { requestValidator } from './validation';

function buildResponse() {
  const response = {} as {
    status: ReturnType<typeof jest.fn>;
    json: ReturnType<typeof jest.fn>;
  };

  response.status = jest.fn(() => response);
  response.json = jest.fn(() => response);

  return response;
}

describe('requestValidator', () => {
  test('requires SDK signing headers for mounted batch ingestion route', () => {
    const request = {
      method: 'POST',
      path: '/v1/errors/report-batch',
      originalUrl: '/api/v1/errors/report-batch',
      headers: {
        'content-type': 'application/json',
      },
    };
    const response = buildResponse();
    const next = jest.fn();

    requestValidator(request as never, response as never, next);

    expect(next).not.toHaveBeenCalled();
    expect(response.status).toHaveBeenCalledWith(400);
    expect(response.json).toHaveBeenCalledWith({
      error: 'Bad Request',
      message: 'Missing required headers',
      missing: [
        'x-device-id',
        'x-app-version',
        'x-timestamp',
        'x-signature',
      ],
    });
  });
});
