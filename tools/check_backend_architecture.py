"""Check backend import direction without loading application code."""

import ast
from importlib.util import resolve_name
from pathlib import Path

FORBIDDEN = {
    "models": {"api", "services", "schemas"},
    "schemas": {"api", "services", "models", "db"},
    "services": {"api"},
    "db": {"api", "services"},
}

# Existing schemas share these enums; ORM classes remain forbidden.
SCHEMA_ENUMS = {
    "anfilada.models.battle": {"BattleMode", "BattleStatus", "RoundKind"},
    "anfilada.models.visit": {"VisitMode"},
}


def violations(path: Path, source: str) -> list[str]:
    layer = path.parts[0]
    forbidden = FORBIDDEN.get(layer, set())
    package = ".".join(("anfilada", *path.parent.parts))
    errors = []
    for node in ast.walk(ast.parse(source)):
        imports: list[str] = []
        if isinstance(node, ast.Import):
            imports = [alias.name for alias in node.names]
        elif isinstance(node, ast.ImportFrom):
            module = node.module or ""
            if node.level:
                module = resolve_name("." * node.level + module, package)
            if (
                layer == "schemas"
                and module in SCHEMA_ENUMS
                and {alias.name for alias in node.names} <= SCHEMA_ENUMS[module]
            ):
                continue
            imports = [module, *(f"{module}.{alias.name}" for alias in node.names)]
        for module in imports:
            parts = module.split(".")
            if len(parts) >= 2 and parts[0] == "anfilada" and parts[1] in forbidden:
                errors.append(f"{path}:{node.lineno}: {layer} must not import {module}")
    return errors


def main() -> None:
    root = Path(__file__).resolve().parents[1] / "backend/src/anfilada"
    errors = []
    for path in sorted(root.rglob("*.py")):
        errors.extend(
            violations(path.relative_to(root), path.read_text(encoding="utf-8"))
        )
    if errors:
        raise SystemExit("\n".join(errors))
    print("Backend import boundaries: OK")


if __name__ == "__main__":
    main()
