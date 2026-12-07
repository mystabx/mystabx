from research.sim import SimClient


def main() -> None:
    client = SimClient()
    print(client.snapshot())


if __name__ == "__main__":
    main()
