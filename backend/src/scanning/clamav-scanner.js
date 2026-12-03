import { createConnection } from "node:net";
import { once } from "node:events";

export function createClamAvScanner({ host, port, timeoutMs = 30_000 }) {
  if (!host || !Number.isInteger(port) || port < 1 || port > 65535) {
    throw new Error("Valid ClamAV host and port are required");
  }

  return Object.freeze({
    async scanStream(readable) {
      const socket = createConnection({ host, port });
      socket.setTimeout(timeoutMs, () => {
        socket.destroy(Object.assign(new Error("Malware scanner timed out"), { code: "SCANNER_TIMEOUT" }));
      });

      let response = "";
      let responseSettled = false;
      let resolveResponse;
      let rejectResponse;
      const responsePromise = new Promise((resolve, reject) => {
        resolveResponse = resolve;
        rejectResponse = reject;
      });
      responsePromise.catch(() => {});
      socket.on("data", (chunk) => {
        response += chunk.toString("utf8");
        if (!responseSettled && response.includes("\0")) {
          responseSettled = true;
          resolveResponse(response.split("\0", 1)[0]);
        }
      });
      socket.on("error", (error) => {
        if (!responseSettled) {
          responseSettled = true;
          rejectResponse(error);
        }
      });
      socket.on("close", () => {
        if (!responseSettled) {
          responseSettled = true;
          rejectResponse(new Error("Malware scanner closed without a result"));
        }
      });

      try {
        await once(socket, "connect");
        const write = async (chunk) => {
          if (!socket.write(chunk)) await once(socket, "drain");
        };

        await write(Buffer.from("zINSTREAM\0", "ascii"));
        for await (const chunk of readable) {
          const header = Buffer.allocUnsafe(4);
          header.writeUInt32BE(chunk.length, 0);
          await write(header);
          await write(chunk);
        }
        await write(Buffer.alloc(4));
        const result = await responsePromise;

        if (/\bFOUND\b/.test(result)) return Object.freeze({ status: "infected" });
        if (/\bOK\b/.test(result)) return Object.freeze({ status: "clean" });
        throw Object.assign(new Error("Malware scanner returned an unrecognised result"), { code: "SCANNER_INVALID_RESPONSE" });
      } finally {
        socket.destroy();
      }
    }
  });
}
