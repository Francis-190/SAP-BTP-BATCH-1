const cds = require("@sap/cds");
const path = require("path");
const fs = require("fs");

// ---------- Dev user switcher (local only) ----------
const USERS = ['alice', 'bob', 'carol', 'dave', 'erin', 'super'];

const BASE = 'http://localhost:4004/odata/v4/';

const HOME = {
    alice: BASE + 'insurance/Claims',
    bob:   BASE + 'investigation/Investigations',
    carol: BASE + 'insurance/Claims',
    dave:  BASE + 'payout/Payouts',
    erin:  BASE + 'main/Employees',
    super: BASE + 'insurance/Claims'
};

const ROLES = {
    alice: 'ClaimsAdjuster',
    bob:   'Investigator',
    carol: 'Approver',
    dave:  'PayoutManager',
    erin:  'Admin',
    super: 'All roles'
};

// Paths where the Basic auth header is injected from the cookie
const AUTH_PATHS = ['/odata/', '/app/', '/download/'];

const hasDevCookie = (req) => /(?:^|;\s*)devuser=/.test(req.headers.cookie || '');

const getUser = (req) => {
    const cookie = req.headers.cookie || '';
    const match = /(?:^|;\s*)devuser=([^;]+)/.exec(cookie);
    const user = match ? decodeURIComponent(match[1]) : null;
    return USERS.includes(user) ? user : 'alice';
};

function setupDevAuth(app) {
    // Never enable in production, and only with mocked auth
    if (cds.env.profiles.includes('production')) return;
    if (cds.env.requires.auth.kind !== 'mocked') return;

    console.log('[dev-auth] Development user switcher loaded');

    app.get('/dev-users', (req, res) => {
        const current = getUser(req);
        const links = USERS.map(u =>
            `<li><a href="/dev-login/${u}">${u}</a> (${ROLES[u]})${u === current ? ' <b>&larr; current</b>' : ''}</li>`
        ).join('');
        res.send(`<h3>Switch dev user</h3><ul>${links}</ul>`);
    });

    app.get('/dev-login/:user', (req, res) => {
        const user = req.params.user;
        if (!USERS.includes(user)) return res.status(404).send('Unknown user');

        res.cookie('devuser', user, {
            path: '/',
            maxAge: 24 * 60 * 60 * 1000,
            sameSite: 'lax',
            httpOnly: true
        });

        console.log(`[dev-auth] Switched user to: ${user}`);
        res.redirect(HOME[user]);
    });

    // Shows the user the cookie maps to, and what the browser is actually sending
    app.get('/dev-whoami', (req, res) => {
        const user = getUser(req);
        res.json({
            cookieUser: hasDevCookie(req) ? user : null,
            role: ROLES[user],
            note: hasDevCookie(req)
                ? 'Cookie present: it overrides any cached browser credentials.'
                : 'No cookie yet: visit /dev-users and pick a user.'
        });
    });

    // Inject Basic auth from the cookie
    app.use((req, res, next) => {
        if (AUTH_PATHS.some(p => req.path.startsWith(p))) {
            // curl / Postman / EchoAPI send their own header and no devuser cookie: keep theirs.
            // A browser with the devuser cookie always wins over cached credentials (e.g. admin:admin).
            if (req.headers.authorization && !hasDevCookie(req)) return next();

            const user = getUser(req);
            req.headers.authorization =
                'Basic ' + Buffer.from(`${user}:${user}`).toString('base64');

            console.log(`[dev-auth] ${user} -> ${req.method} ${req.path}`);
        }
        next();
    });
}

// ---------- Excel download ----------
function setupDownloads(app) {
    app.get("/download/pending-claims", (req, res) => {
        const filePath = path.join(process.cwd(), "exports", "Pending_Claims.xlsx");

        console.log("Checking Excel file:", filePath);

        if (!fs.existsSync(filePath)) {
            return res.status(404).send("Pending Claims Excel file not found.");
        }

        res.download(filePath, "Pending_Claims.xlsx", (err) => {
            if (err) console.error("Excel download error:", err);
        });
    });
}

// ---------- Bootstrap ----------
cds.on("bootstrap", (app) => {
    setupDevAuth(app);
    setupDownloads(app);
});

module.exports = cds.server;