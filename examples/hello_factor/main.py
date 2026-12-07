from research.factor import FactorSpec, compile_plan


def main() -> None:
    plan = compile_plan(FactorSpec(name="mom_20", inputs=["close"], asof_ts=0))
    print(plan)


if __name__ == "__main__":
    main()
