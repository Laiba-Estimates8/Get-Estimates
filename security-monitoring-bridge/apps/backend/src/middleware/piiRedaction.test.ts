import { describe, expect, jest, test } from '@jest/globals';
import type { Request, Response } from 'express';
import { piiRedaction } from './piiRedaction';

describe('piiRedaction middleware', () => {
  test('returns 413 for oversized payload after sanitization', () => {
    const req = {
      body: {
        message: 'oversized',
        errorType: 'OversizedError',
        customData: {
          blobs: Array.from({ length: 100 }, () => 'x'.repeat(2048)),
        },
      },
    } as Partial<Request> as Request;

    const json = jest.fn();
    const status = jest.fn(() => ({ json }));
    const res = {
      status,
    } as unknown as Response;

    const next = jest.fn();

    piiRedaction(req, res, next);

    expect(next).not.toHaveBeenCalled();
    expect(status).toHaveBeenCalledWith(413);
    expect(json).toHaveBeenCalled();
  });
});
