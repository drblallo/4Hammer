// Loads module.wasm, which holds the rules, and gives them what they take from
// outside: the memory, and the functions of the runtime of rlc that they call.
// game.js expects each function with an underscore before its name.
//
// When the rules start to use another function of the runtime the page does not
// start, and the error says its name. It goes in `env`.

const encoder = new TextEncoder();
const decoder = new TextDecoder();

export default async function createModule() {
  const response = await fetch(new URL("module.wasm", import.meta.url));
  if (!response.ok) throw new Error(`module.wasm: ${response.status} ${response.statusText}`);

  let memory, bytes, view;
  // the memory grows by moving to another buffer
  const refresh = () => {
    if (bytes?.buffer === memory.buffer) return;
    bytes = new Uint8Array(memory.buffer);
    view = new DataView(memory.buffer);
  };

  // ---- the allocator. Blocks have sizes that are powers of two, and one that is
  // freed is used again for the same size. The 8 bytes before one hold its power.
  const free = Array.from({ length: 32 }, () => []);
  let end;
  const malloc = (size) => {
    const power = Math.max(4, 32 - Math.clz32((size >>> 0) + 7));
    const again = free[power].pop();
    if (again !== undefined) return again;
    const start = end;
    const next = start + 2 ** power;
    if (next > memory.buffer.byteLength) {
      // a quarter more, since the buffer may be copied
      const missing = Math.max(next - memory.buffer.byteLength, memory.buffer.byteLength / 4);
      try {
        memory.grow(Math.ceil(missing / 65536));
      } catch {
        return 0;
      }
      refresh();
    }
    end = next;
    view.setUint32(start, power, true);
    return start + 8;
  };
  const release = (address) => {
    if (address !== 0) free[view.getUint32(address - 8, true)].push(address);
  };

  // ---- texts. A String is the address of its characters, its size with the 0
  // at the end, and its capacity.
  const textAt = (address) => decoder.decode(bytes.subarray(address, bytes.indexOf(0, address)));
  const append = (string, text) => {
    const added = encoder.encode(text);
    const size = Number(view.getBigInt64(string + 8, true));
    const needed = size + added.length;
    if (needed > Number(view.getBigInt64(string + 16, true))) {
      const old = view.getUint32(string, true);
      const grown = malloc(needed * 2);
      if (grown === 0) throw new Error("out of memory");
      bytes.copyWithin(grown, old, old + size);
      release(old);
      view.setUint32(string, grown, true);
      view.setBigInt64(string + 16, BigInt(needed * 2), true);
    }
    const start = view.getUint32(string, true) + size - 1;
    bytes.set(added, start);
    bytes[start + added.length] = 0;
    view.setBigInt64(string + 8, BigInt(needed), true);
  };

  // the first argument of a function of rlc is where its result goes
  const env = {
    malloc,
    free: release,
    strlen: (address) => bytes.indexOf(0, address) - address,
    puts: (address) => (console.log(textAt(address)), 0),
    fflush: () => 0,
    abort: () => { throw new Error("the rules stopped"); },
    rl_print_string__String: (string) => console.log(textAt(view.getUint32(string, true))),
    rl_append_to_string__int64_t_String: (value, out) => append(out, String(view.getBigInt64(value, true))),
    rl_is_alphanumeric__int8_t_r_bool: (result, character) => {
      bytes[result] = /[0-9A-Za-z]/.test(String.fromCharCode(bytes[character])) ? 1 : 0;
    },
    rl_parse_string__int64_t_String_int64_t_r_bool: (result, value, string, position) => {
      const at = view.getBigInt64(position, true);
      const found = /^\s*([+-]?)(\d+)/.exec(textAt(view.getUint32(string, true) + Number(at)));
      const number = found && (found[1] === "-" ? -BigInt(found[2]) : BigInt(found[2]));
      bytes[result] = found && number === BigInt.asIntN(64, number) ? 1 : 0;
      if (bytes[result] === 0) return;
      view.setBigInt64(value, number, true);
      view.setBigInt64(position, at + BigInt(found[0].length), true);
    },
    // there are no files in a page
    rl_load_file__String_String_r_bool: (result) => { bytes[result] = 0; },
    rl_sqrt__double_r_double: (result, value) => view.setFloat64(result, Math.sqrt(view.getFloat64(value, true)), true),
  };

  const { instance } = await WebAssembly.instantiate(await response.arrayBuffer(), { env });
  memory = instance.exports.memory;
  // aligned to 8, as the numbers in it need
  end = Math.ceil(instance.exports.__heap_base.value / 8) * 8;
  refresh();

  const module = { _malloc: malloc, _free: release, get HEAPU8() { refresh(); return bytes; } };
  for (const [name, value] of Object.entries(instance.exports)) {
    if (typeof value === "function") module[`_${name}`] = value;
  }
  return module;
}
