import assert from 'node:assert/strict';
import { test } from 'node:test';
import { amountsInText, looksLikePureOtp, rupeesToPaise, safeEqual, toEpochMs } from '../src/util.js';

test('rupeesToPaise', () => {
  assert.equal(rupeesToPaise('1,250.50'), 125050);
  assert.equal(rupeesToPaise('Rs.250'), 25000);
  assert.equal(rupeesToPaise('₹ 49.9'), 4990);
  assert.equal(rupeesToPaise('abc'), null);
});

test('amountsInText finds every written amount', () => {
  const s = 'Rs.349.00 debited from A/C XX1234. Avl Bal INR 48,250.50';
  assert.deepEqual([...amountsInText(s)].sort((a, b) => a - b), [34900, 4825050]);
});

test('pure OTPs are refused, money SMS that mention OTP are not', () => {
  assert.equal(looksLikePureOtp('123456 is your OTP for login. Do not share.'), true);
  assert.equal(looksLikePureOtp('Rs.500 debited from A/C XX1234. Not you? Never share OTP.'), false);
});

test('misc', () => {
  assert.equal(safeEqual('abc', 'abc'), true);
  assert.equal(safeEqual('abc', 'abd'), false);
  assert.equal(toEpochMs(1700000000), 1700000000000);
  assert.equal(toEpochMs('2026-12-23T00:00:00Z'), Date.UTC(2026, 11, 23));
});
