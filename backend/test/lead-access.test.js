import { test, before, after } from 'node:test';
import assert from 'node:assert/strict';
import mongoose from 'mongoose';
import { MongoMemoryServer } from 'mongodb-memory-server';
import { Lead } from '../src/Models/leads.model.js';
import { LeadPurchase } from '../src/Models/lead.purchase.model.js';
import { getAllLeads, getLeadDetailsById } from '../src/Controllers/Admin/leads.controller.js';
import { optionalAuth } from '../src/Middlewares/auth.middleware.js';

const id = new mongoose.Types.ObjectId('507f1f77bcf86cd799439011');
const categoryId = new mongoose.Types.ObjectId();
const buyerId = new mongoose.Types.ObjectId();
const otherUserId = new mongoose.Types.ObjectId();
let mongo;

before(async () => {
  mongo = await MongoMemoryServer.create({ binary: { version: '7.0.24' } });
  await mongoose.connect(mongo.getUri());
  const lead = {
    _id: id, leadDisplayId: 'NL99439011', title: 'Apartment repaint enquiry',
    description: 'Repaint an apartment', category: categoryId, city: 'Delhi', state: 'Delhi',
    buyersCount: 3, maxBuyers: 3, expiresAt: new Date('2099-01-01'),
    primaryPhone: '9876543210', email: 'client@example.com', customerName: 'Client',
    address: 'Private address', areaLocality: 'Private locality', buyers: [buyerId], price: 275,
  };
  await Lead.collection.insertMany([
    lead,
    { ...lead, _id: new mongoose.Types.ObjectId(), leadDisplayId: 'NLTESTOTHER', category: new mongoose.Types.ObjectId() },
  ]);
  await LeadPurchase.create({ lead: id, user: buyerId, quantity: 1 });
}, { timeout: 900000 });

after(async () => {
  await mongoose.disconnect();
  if (mongo) await mongo.stop();
});

function response() {
  return { statusCode: 200, body: null,
    set() { return this; },
    status(code) { this.statusCode = code; return this; },
    json(body) { this.body = body; return this; } };
}

test('guest details hide contacts and calculate capacity from buyersCount', async () => {
  const res = response();
  await getLeadDetailsById({ params: { id } }, res);
  assert.equal(res.statusCode, 200);
  assert.equal(res.body.data.isPurchased, false);
  assert.equal(res.body.data.primaryPhone, null);
  assert.equal(res.body.data.address, null);
  assert.equal(res.body.data.areaLocality, null);
  assert.equal(res.body.data.buyers, undefined);
  assert.equal(res.body.data.status, 'SOLD_OUT');
});

test('only a recorded purchase belonging to the current user unlocks contacts', async () => {
  let res = response();
  await getLeadDetailsById({ user: { id: buyerId }, params: { id } }, res);
  assert.equal(res.statusCode, 200);
  assert.equal(res.body.data.isPurchased, true);
  assert.equal(res.body.data.primaryPhone, '9876543210');
  assert.equal(res.body.data.areaLocality, 'Private locality');
  assert.equal(res.body.data.buyers, undefined);
  res = response();
  await getLeadDetailsById({ user: { id: otherUserId }, params: { id } }, res);
  assert.equal(res.statusCode, 200);
  assert.equal(res.body.data.isPurchased, false);
  assert.equal(res.body.data.primaryPhone, null);
});

test('listing marks paid purchases but never includes client contacts', async () => {
  const res = response();
  await getAllLeads({ user: { id: buyerId }, query: {} }, res);
  assert.equal(res.statusCode, 200);
  const purchased = res.body.data.find(lead => String(lead._id) === String(id));
  assert.equal(purchased.isPurchased, true);
  assert.equal(purchased.status, 'SOLD_OUT');
  assert.equal(purchased.primaryPhone, undefined);
  assert.equal(purchased.email, undefined);
  assert.equal(res.body.data.filter(lead => lead.isPurchased).length, 1);
});

test('optional authentication allows guests and rejects invalid supplied tokens', async () => {
  let called = false;
  await optionalAuth({ header: () => undefined }, response(), () => { called = true; });
  assert.equal(called, true);
  called = false;
  const res = response();
  await optionalAuth({ header: () => 'Bearer invalid' }, res, () => { called = true; });
  assert.equal(res.statusCode, 401);
  assert.equal(called, false);
});

test('category ID filtering includes assigned leads even when the title lacks the category name', async () => {
  const res = response();
  await getAllLeads({ query: { category: String(categoryId) } }, res);
  assert.equal(res.statusCode, 200);
  assert.deepEqual(res.body.data.map(lead => String(lead._id)), [String(id)]);
  assert.equal(res.body.data[0].title, 'Apartment repaint enquiry');
});
