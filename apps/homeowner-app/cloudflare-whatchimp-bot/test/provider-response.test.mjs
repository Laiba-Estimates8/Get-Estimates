import {test} from 'node:test';
import assert from 'node:assert/strict';
import {providerAccepted} from '../src/provider-response.ts';

test('HTTP success with provider rejection never confirms assignment', () => {
  for (const response of [{status:0}, {success:false}, {status:'success',error:'denied'}, {}, null, 'OK']) {
    assert.equal(providerAccepted(true,response),false);
  }
});
test('explicit provider acceptance requires HTTP success', () => {
  for (const response of [{status:1},{status:'success'},{success:true}]) {
    assert.equal(providerAccepted(true,response),true);
    assert.equal(providerAccepted(false,response),false);
  }
});
