// Seeds realistic SYNTHETIC members, accounts, a loan, shares and notifications into an ISOLATED
// SACCO API (packaged jar, throwaway database at migration V52) through the staff API, so the
// Flutter integration tests can compare what the app shows with the books. Never point this at a
// real installation. Usage: node seed_real_data.mjs   (environment variables as in real_api_test.dart)
import { execSync } from "node:child_process";
const API = process.env.SACCO_REAL_API ?? "http://127.0.0.1:18080", TENANT = process.env.SACCO_REAL_TENANT ?? "FLUT", DB = process.env.SACCO_REAL_DB ?? "sacco_fms_http", PG = process.env.SACCO_REAL_PG ?? "sacco-fms-core-postgres-1";
const PASS = process.env.SACCO_REAL_ADMIN_PASSWORD, sql = (q) => execSync(`docker exec ${PG} psql -U sacco -d ${DB} -Atc "${q.replace(/"/g, '\\"')}"`, { encoding: "utf8" }).trim();
async function http(method, path, body, token) { const r = await fetch(API + path, { method, headers: { "content-type": "application/json", ...(token ? { authorization: "Bearer " + token } : {}) }, body: body === undefined ? undefined : JSON.stringify(body) }); const text = await r.text(); let j = null; try { j = JSON.parse(text); } catch { /* none */ } return { s: r.status, j, text }; }
const login = async (e) => (await http("POST", "/api/v1/auth/login", { tenantCode: TENANT, email: e, password: PASS })).j.accessToken;
const adm = await login("admin@flut.local"), adm2 = await login("admin2@flut.local");
const ok = (r, w) => { if (r.s !== 200) throw new Error(`${w}: ${r.s} ${r.text.slice(0, 300)}`); return r.j; };
const iso = (n) => new Date(Date.now() + n * 864e5).toISOString().slice(0, 10);

const gl = async (code, type) => ok(await http("POST", "/api/v1/ledger/accounts", { accountCode: code, name: code, accountType: type }, adm), "gl " + code).id;
const cash = await gl("1000", "ASSET"), liab = await gl("2000", "LIABILITY"), exp = await gl("5000", "EXPENSE"), accrued = await gl("2100", "LIABILITY"), portfolio = await gl("1300", "ASSET"), interestIncome = await gl("4200", "INCOME"), penaltyIncome = await gl("4300", "INCOME"), equity = await gl("3100", "EQUITY");
ok(await http("POST", "/api/v1/ledger/periods", { code: "PSEED", startDate: iso(-400), endDate: iso(400) }, adm), "period");
const product = ok(await http("POST", "/api/v1/products", { code: "ORD", name: "Ordinary savings", type: "SAVINGS", annualRate: "0", effectiveFrom: iso(-400) }, adm), "product").id;
const pol = ok(await http("POST", `/api/v1/products/${product}/policies`, { effectiveFrom: iso(-400), annualRate: "0", minimumBalance: "0", minimumAmount: "1", maximumAmount: "1000000" }, adm), "policy");
ok(await http("POST", `/api/v1/products/${product}/policies/${pol.id}/approve`, null, adm2), "policy approve");
ok(await http("PUT", "/api/v1/mobile-admin/settings", { enabled: true, otpProvider: "OUTBOX", requireStaffApproval: false, recoveryRequiresApproval: false, maxFailedLogins: 3, maxDevices: 3 }, adm), "mobile settings");
const br1 = ok(await http("POST", "/api/v1/admin/branches", { code: "BR1", name: "Main branch", openedOn: iso(-60) }, adm), "branch").id, br2 = ok(await http("POST", "/api/v1/admin/branches", { code: "BR2", name: "Second branch", openedOn: iso(-60) }, adm), "branch").id;

const member = async (no, name, phone, branch, extra = {}) => { const id = ok(await http("POST", "/api/v1/members", { memberNumber: no, fullName: name, phone, ...extra }, adm), "member " + no).id; sql(`update members set branch_id='${branch}', email='${no.toLowerCase()}@example.org' where id='${id}'`); return id; };
const mA = await member("REAL-A", "Amina Bekele", "0911223341", br1), mB = await member("REAL-B", "Bekele Tadesse", "0911223342", br2), mC = await member("REAL-C", "Chaltu Alemu", "0911223343", br1);
const open = async (m, no) => ok(await http("POST", "/api/v1/savings/accounts", { memberId: m, productId: product, accountNumber: no, liabilityGlId: liab, interestExpenseGlId: exp, accruedInterestGlId: accrued }, adm), "account " + no).id;
const a1 = await open(mA, "RA-001"), a2 = await open(mA, "RA-002"), b1 = await open(mB, "RB-001"), c1 = await open(mC, "RC-001");
const dep = async (a, amt, k) => ok(await http("POST", `/api/v1/savings/accounts/${a}/deposits`, { amount: amt, cashGlId: cash, idempotencyKey: k }, adm), "deposit");
const wd = async (a, amt, k) => ok(await http("POST", `/api/v1/savings/accounts/${a}/withdrawals`, { amount: amt, cashGlId: cash, idempotencyKey: k }, adm), "withdrawal");
for (let i = 1; i <= 34; i++) { await dep(a1, (100 + i * 7.25).toFixed(2), `a1-d${i}`); if (i % 4 === 0) await wd(a1, (20 + i).toFixed(2), `a1-w${i}`); }
await dep(a2, "250.00", "a2-d1"); await dep(b1, "4100.75", "b1-d1"); await dep(c1, "90.00", "c1-d1");
// a hold on A's first account so available differs from balance
const hold = await http("POST", `/api/v1/savings/accounts/${a1}/holds`, { amount: "150.00", reason: "Synthetic hold", referenceType: "MANUAL", referenceId: "hold-1", idempotencyKey: "seed-hold-1" }, adm);
console.log("hold:", hold.s);

// loan for A (disbursed into her account) and a repayment
const terms = { effectiveFrom: iso(-1), minAmount: "1000.00", maxAmount: "100000.00", minInstallments: 3, maxInstallments: 36, interestMethod: "DECLINING_BALANCE", annualRate: "0.15", dayCount: "ACT_365", amortization: "EQUAL_INSTALLMENT", repaymentFrequency: "MONTHLY", portfolioGlId: portfolio, interestIncomeGlId: interestIncome, penaltyIncomeGlId: penaltyIncome };
const lp = ok(await http("POST", "/api/v1/loan-products", { code: "PORT", name: "Business loan", terms }, adm), "loan product");
const lpId = lp.productId; ok(await http("POST", `/api/v1/loan-products/${lpId}/versions/${lp.id}/activate`, null, adm2), "loan product activate");
const app = ok(await http("POST", "/api/v1/loans/applications", { memberId: mA, productId: lpId, amount: "6000.00", installments: 6, purpose: "Shop stock", idempotencyKey: "seed-loan-1" }, adm2), "application");
ok(await http("POST", `/api/v1/loans/applications/${app.id}/submit`, null, adm2), "submit");
ok(await http("POST", `/api/v1/loans/applications/${app.id}/assessments`, { recommendation: "APPROVE", monthlyIncome: "5000.00", riskGrade: "B", narrative: "Synthetic" }, adm2), "assess");
ok(await http("POST", `/api/v1/loans/applications/${app.id}/approve`, null, adm), "approve");
const loanId = ok(await http("POST", `/api/v1/loans/applications/${app.id}/disburse`, { channel: "SAVINGS_ACCOUNT", savingsAccountId: a1, idempotencyKey: "seed-dis-1" }, adm), "disburse").id;
// make the first installment overdue in this throwaway database so the engine computes real arrears
sql(`alter table loan_installments disable trigger user`);  // the schedule is immutable in a real installation; only this throwaway database is altered
const moved = sql(`update loan_installments set due_date = due_date - interval '75 days' where loan_id='${loanId}' and installment_no=1 returning 1`).trim().split(String.fromCharCode(10))[0].trim();
sql(`alter table loan_installments enable trigger user`);
console.log("installment 1 moved into the past:", moved === "1");
const rep = await http("POST", `/api/v1/loans/${loanId}/repayments`, { channel: "SAVINGS_ACCOUNT", amount: "300.00", savingsAccountId: a1, idempotencyKey: "seed-rp-1" }, adm);
console.log("repayment:", rep.s, rep.s !== 200 ? rep.text.slice(0, 200) : "");

// shares for A
const sp = ok(await http("POST", "/api/v1/shares/products", { code: "ORD", name: "Ordinary share", nominalValue: "100.00", minShares: 1, minInitialShares: 5, maxShares: 50, classification: "EQUITY", classificationEvidence: "Board policy AP-3", capitalGlId: equity, effectiveFrom: iso(-1) }, adm), "share product").id;
ok(await http("POST", `/api/v1/shares/products/${sp}/activate`, null, adm2), "share activate");
ok(await http("POST", "/api/v1/shares/purchases", { memberId: mA, productId: sp, shares: 8, channel: "SAVINGS_ACCOUNT", savingsAccountId: a1, idempotencyKey: "seed-sh-1" }, adm), "shares");

// in-app notifications (sent), for A and B, plus rows that must never appear
const note = (m, ch, st, subj, key) => sql(`insert into notifications(id,tenant_id,member_id,channel,purpose,status,subject,body,source_type,dedupe_key) select gen_random_uuid(),tenant_id,'${m}','${ch}','SERVICE','${st}','${subj}','Body of ${subj}','SEED','${key}' from members where id='${m}'`);
for (let i = 1; i <= 30; i++) note(mA, "IN_APP", "SENT", `Notice ${i} for A`, "na" + i);
note(mA, "SMS", "SENT", "sms-not-inbox", "na-sms"); note(mA, "IN_APP", "PENDING", "pending-not-shown", "na-pend"); note(mB, "IN_APP", "SENT", "Private message for B", "nb1");

console.log(JSON.stringify({ tenant: TENANT, members: { A: mA, B: mB, C: mC }, accounts: { a1, a2, b1, c1 }, loanId, branch: { br1, br2 } }));
