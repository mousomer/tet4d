// tet4d.command through any node-postgres compatible pool.
import {fromSqlState} from "../errors.js";

export const postgresStore = pool => ({
  command: (op, args, identity) => pool.query("select tet4d.command($1,$2,$3) as data", [op, args, identity])
    .then(result => result.rows[0].data, error => { throw fromSqlState(String(error.code)); }),
});
