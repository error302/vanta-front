"""Read-only verification of the running local Rojo server's place restriction."""
from urllib.request import build_opener, ProxyHandler
from sync_studio_mcp import CANONICAL_PLACE_ID, load_mappings


def validate_handshake(info):
    if (
        info.get("projectName") != "VANTA_FRONT"
        or info.get("expectedPlaceIds") != [CANONICAL_PLACE_ID]
        or not info.get("serverVersion")
    ):
        raise ValueError("Rojo is not restricted to the canonical VANTA_FRONT place.")
    return info["serverVersion"]


def main():
    load_mappings()
    # Rojo 7 returns MessagePack. Use the already-installed decoder; fail
    # closed if unavailable, rather than approve a server by substring.
    import msgpack

    opener = build_opener(ProxyHandler({}))
    with opener.open("http://127.0.0.1:34872/api/rojo", timeout=4) as response:
        info = msgpack.unpackb(response.read(), raw=False)
    version = validate_handshake(info)
    print(f"VANTA_FRONT Rojo {version}, canonical place {CANONICAL_PLACE_ID}, localhost:34872.")


if __name__ == "__main__":
    main()
