// Stubs document.modelContext and exercises every registered tool.
// Usage: node test/harness.js
const fs = require('fs'), path = require('path');
const data = JSON.parse(fs.readFileSync(path.join(__dirname, '../tapegeeks/webmcp-data.json'), 'utf8'));
const registered = [];
global.window = { tgWebMCPConfig: { data }, gtag: () => {} };
global.navigator = {}; global.location = { pathname: '/' };
global.document = {
  modelContext: { registerTool: (t) => registered.push(t) },
  getElementById: () => null,
  createElement: () => ({ style: {}, setAttribute() {}, appendChild() {}, querySelector: () => ({ innerHTML: '', appendChild() {} }), remove() {} }),
  body: { appendChild() {} }
};
global.fetch = async () => ({ ok: true, json: async () => data });
global.AbortController = class { constructor() { this.signal = {}; } abort() {} };
eval(fs.readFileSync(path.join(__dirname, '../tapegeeks/webmcp-tools.js'), 'utf8'));
(async () => {
  console.log('registered:', registered.map(t => t.name).join(', '));
  const by = Object.fromEntries(registered.map(t => [t.name, t]));
  for (const t of registered) {
    if (!/Do NOT/i.test(t.description)) throw new Error('missing negative case: ' + t.name);
    if (t.inputSchema.additionalProperties !== false) throw new Error('loose schema: ' + t.name);
  }
  const cases = [
    ['recommend_tape_for_use_case', { body_area: 'foot_heel', goal: 'support_and_pain_relief', condition: 'plantar fasciitis', sweat_or_water: true, experience: 'first_time' }],
    ['find_taping_guide', { body_area: 'shoulder', condition: 'impingement' }],
    ['size_breathe_plus', { age: 9, concern: 'nighttime_congestion' }],
    ['size_breathe_plus', { age: 42, concern: 'snoring', has_nasal_congestion_or_sleep_apnea: true }],
    ['get_shipping_and_duties_info', { country: 'US', order_subtotal: 28 }],
    ['get_wholesale_program_info', { business_type: 'clinic', monthly_volume_rolls: 40 }],
  ];
  for (const [n, a] of cases) {
    const r = await by[n].execute(a, {});
    JSON.stringify(r); // must serialize
    console.log('PASS', n);
  }
  console.log('all', cases.length, 'cases pass');
})();
