const fengari = require('fengari');
const lua = fengari.lua;
const lauxlib = fengari.lauxlib;
const lualib = fengari.lualib;
const fs = require('fs');
const path = require('path');

const toL = fengari.to_luastring;
const toJS = fengari.to_jsstring;

const L = lauxlib.luaL_newstate();
lualib.luaL_openlibs(L);

function luaExec(code) {
  const status = lauxlib.luaL_loadstring(L, toL(code));
  if (status !== 0) {
    const err = toJS(lua.lua_tolstring(L, -1));
    lua.lua_pop(L, 1);
    throw new Error(`Lua load error: ${err}`);
  }
  const r = lua.lua_pcall(L, 0, lua.LUA_MULTRET, 0);
  if (r !== 0) {
    const err = toJS(lua.lua_tolstring(L, -1));
    lua.lua_pop(L, 1);
    throw new Error(`Lua runtime error: ${err}`);
  }
}

// Load bump.lua
const bumpSrc = fs.readFileSync(path.resolve(__dirname, 'bump.lua'), 'utf8');
luaExec(bumpSrc);
// bump is returned and now on stack; also set as global
lua.lua_setglobal(L, 'bump');

let passed = 0, failed = 0;

function assertNil(val, msg) {
  if (val === null || val === undefined) { passed++; }
  else { failed++; console.log(`  FAIL: ${msg} — expected nil, got ${JSON.stringify(val)}`); }
}
function assertNotNil(val, msg) {
  if (val !== null && val !== undefined) { passed++; }
  else { failed++; console.log(`  FAIL: ${msg} — expected non-nil`); }
}
function assertEq(a, b, msg) {
  if (a === b) { passed++; }
  else { failed++; console.log(`  FAIL: ${msg} — expected ${b}, got ${a}`); }
}
function assertNear(a, b, eps, msg) {
  if (Math.abs(a - b) < eps) { passed++; }
  else { failed++; console.log(`  FAIL: ${msg} — expected ~${b}, got ${a}`); }
}

function newWorld() {
  luaExec('_w = bump.newWorld()');
}

function addItem(name, x, y, w, h) {
  luaExec(`_${name} = _w:add('${name}', ${x},${y},${w},${h})`);
}

function firstHit(x1, y1, x2, y2, filterExpr) {
  const filter = filterExpr ? `, ${filterExpr}` : '';
  luaExec(`_hit = _w:querySegmentFirstHit(${x1},${y1},${x2},${y2}${filter})`);
  lua.lua_getglobal(L, toL('_hit'));
  if (lua.lua_isnil(L, -1)) {
    lua.lua_pop(L, 1);
    return null;
  }
  const result = {};
  for (const field of ['ti1', 'ti2', 'x1', 'y1', 'x2', 'y2']) {
    lua.lua_getfield(L, -1, toL(field));
    result[field] = lua.lua_tonumber(L, -1);
    lua.lua_pop(L, 1);
  }
  lua.lua_getfield(L, -1, toL('item'));
  result.item = toJS(lua.lua_tolstring(L, -1));
  lua.lua_pop(L, 2); // item + _hit
  return result;
}

console.log("=== querySegmentFirstHit tests ===\n");

// 1. Empty world
console.log("1. Empty world returns nil");
newWorld();
assertNil(firstHit(0, 0, 1, 1), "empty world");

// 2. Miss
console.log("2. Segment misses all items");
newWorld();
addItem('a', 10, 0, 5, 5);
assertNil(firstHit(0, 10, 20, 10), "miss");

// 3. Border non-touching
console.log("3. Border non-touching");
newWorld();
addItem('a', 10, 0, 5, 5);
assertNil(firstHit(0, 5, 10, 0), "border");

// 4. Nearest hit from 3 items
console.log("4. Nearest hit (forward)");
newWorld();
addItem('a', 5, 0, 5, 10);
addItem('b', 15, 0, 5, 10);
addItem('c', 25, 0, 5, 10);
let hit = firstHit(0, 5, 30, 5);
assertNotNil(hit, "hit exists");
assertEq(hit.item, 'a', "nearest is a");

// 5. Reverse direction
console.log("5. Reversed direction");
hit = firstHit(30, 5, 0, 5);
assertNotNil(hit, "hit exists");
assertEq(hit.item, 'c', "reversed nearest is c");

// 6. Entry/exit coords
console.log("6. Entry/exit coordinates");
hit = firstHit(0, 5, 30, 5);
assertNotNil(hit, "hit exists");
assertEq(hit.x1, 5, "entry x");
assertEq(hit.y1, 5, "entry y");
assertEq(hit.x2, 10, "exit x");
assertEq(hit.y2, 5, "exit y");

// 7. ti values
console.log("7. ti1/ti2 parameters");
assertNear(hit.ti1, 5 / 30, 1e-10, "ti1");
assertNear(hit.ti2, 10 / 30, 1e-10, "ti2");

// 8. Segment too short
console.log("8. Segment too short to reach anything");
assertNil(firstHit(0, 5, 4, 5), "too short");

// 9. Partial segment
console.log("9. Partial segment hits nearest");
hit = firstHit(12, 5, 28, 5);
assertNotNil(hit, "hit exists");
assertEq(hit.item, 'b', "nearest is b");

// 10. Filter excludes nearest
console.log("10. Filter excludes nearest");
hit = firstHit(0, 5, 30, 5, "function(item) return item ~= _a end");
assertNotNil(hit, "hit exists");
assertEq(hit.item, 'b', "filtered nearest is b");

// 11. Filter excludes all
console.log("11. Filter excludes all");
hit = firstHit(0, 5, 30, 5, "function() return false end");
assertNil(hit, "all filtered");

// 12. Filter applied before sorting
console.log("12. Filter applied before selecting nearest");
hit = firstHit(0, 5, 30, 5, "function(item) return item == _b or item == _c end");
assertNotNil(hit, "hit exists");
assertEq(hit.item, 'b', "correct after filter");

// 13. Filter + reverse direction
console.log("13. Filter + reverse direction");
hit = firstHit(30, 5, 0, 5, "function(item) return item ~= _c end");
assertNotNil(hit, "hit exists");
assertEq(hit.item, 'b', "filtered reverse nearest");

// 14. Consistency with querySegment
console.log("14. Consistency with querySegment (same first item)");
luaExec('_items, _len = _w:querySegment(0,5,30,5)');
lua.lua_getglobal(L, toL('_items'));
lua.lua_rawgeti(L, -1, 1);
const qItem = toJS(lua.lua_tolstring(L, -1));
lua.lua_pop(L, 2);
hit = firstHit(0, 5, 30, 5);
assertEq(hit.item, qItem, "matches querySegment first item");

console.log(`\n=== Results: ${passed} passed, ${failed} failed ===`);
process.exit(failed > 0 ? 1 : 0);
