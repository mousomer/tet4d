// A disposable issuer for tests. It proves the identity port, not a product.
// Subjects differ from handles on purpose, as with most real providers.
import {createHmac, randomBytes, randomUUID, scryptSync, timingSafeEqual} from "node:crypto";
import {Refusal} from "../src/errors.js";

export function testIdentity(issuer = "https://issuer-one.test", lifetime = 3600) {
  const users = new Map(), sessions = new Map(), key = randomBytes(32);
  const hash = (password, salt) => scryptSync(password, salt, 32, {N: 1024});
  const secure = password => { const salt = randomBytes(16); return {salt, hash: hash(password, salt)}; };
  const sign = text => createHmac("sha256", key).update(text).digest("base64url");
  const find = handle => users.get(handle) ?? (() => { throw new Refusal("denied"); })();
  const port = {
    issuer, users, down: false,
    async create(handle, password) {
      if (port.down) throw new Refusal("unavailable");
      const subject = "person|" + randomUUID();
      users.set(handle, {subject, ...secure(password)});
      return subject;
    },
    async authenticate(handle, password) {
      const user = find(handle);
      if (!timingSafeEqual(user.hash, hash(password, user.salt))) throw new Refusal("denied");
      const session = "sitting/" + randomUUID();
      sessions.set(session, {subject: user.subject});
      return issue(session);
    },
    async verify(token) {
      const [text, mark] = token.split("~");
      if (mark !== sign(text)) throw new Refusal("unauthenticated");
      const {session, until} = JSON.parse(Buffer.from(text, "base64url"));
      if (!sessions.has(session) || until < Date.now()) throw new Refusal("unauthenticated");
      return {issuer, subject: sessions.get(session).subject, session};
    },
    async renew(renewal) {
      const [session] = [...sessions].find(([, s]) => s.renewal === renewal) ?? [];
      if (!session) throw new Refusal("unauthenticated");
      return issue(session);
    },
    async revoke(token) { sessions.delete((await port.verify(token)).session); },
    async setPassword(handle, password) {
      if (port.down) throw new Refusal("unavailable");
      Object.assign(find(handle), secure(password));
    },
    async remove(handle) {
      if (port.down) throw new Refusal("unavailable");
      const user = users.get(handle);
      users.delete(handle);
      for (const [id, s] of sessions) if (s.subject === user?.subject) sessions.delete(id);
    },
  };
  function issue(session) {
    const text = Buffer.from(JSON.stringify({session, until: Date.now() + lifetime * 1000})).toString("base64url");
    const state = sessions.get(session);
    state.renewal = randomUUID();
    return {identity: {issuer, subject: state.subject, session}, token: text + "~" + sign(text), renewal: state.renewal, expires_in: lifetime};
  }
  return port;
}
