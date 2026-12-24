"""AST node definitions for KLang Stage-0."""

from __future__ import annotations

from dataclasses import dataclass, field


@dataclass
class SourceSpan:
    line: int
    col: int


@dataclass
class Program:
    declarations: list[Decl] = field(default_factory=list)


class Decl:
    pass


@dataclass
class Param:
    name: str
    type_name: str
    span: SourceSpan


@dataclass
class ExternFnDecl(Decl):
    name: str
    params: list[Param]
    return_type: str
    span: SourceSpan


@dataclass
class FnDecl(Decl):
    name: str
    params: list[Param]
    return_type: str
    body: list[Stmt]
    exported: bool
    span: SourceSpan


class Stmt:
    pass


@dataclass
class LetStmt(Stmt):
    name: str
    type_name: str
    value: Expr
    span: SourceSpan


@dataclass
class AssignStmt(Stmt):
    name: str
    value: Expr
    span: SourceSpan


@dataclass
class IfStmt(Stmt):
    cond: Expr
    then_body: list[Stmt]
    else_body: list[Stmt]
    span: SourceSpan


@dataclass
class WhileStmt(Stmt):
    cond: Expr
    body: list[Stmt]
    span: SourceSpan


@dataclass
class ReturnStmt(Stmt):
    value: Expr | None
    span: SourceSpan


@dataclass
class BreakStmt(Stmt):
    span: SourceSpan


@dataclass
class ContinueStmt(Stmt):
    span: SourceSpan


@dataclass
class ExprStmt(Stmt):
    expr: Expr
    span: SourceSpan


class Expr:
    pass


@dataclass
class IntLit(Expr):
    value: int
    span: SourceSpan


@dataclass
class BoolLit(Expr):
    value: bool
    span: SourceSpan


@dataclass
class StringLit(Expr):
    value: bytes
    span: SourceSpan


@dataclass
class VarExpr(Expr):
    name: str
    span: SourceSpan


@dataclass
class UnaryExpr(Expr):
    op: str
    operand: Expr
    span: SourceSpan


@dataclass
class BinaryExpr(Expr):
    op: str
    left: Expr
    right: Expr
    span: SourceSpan


@dataclass
class CallExpr(Expr):
    callee: str
    args: list[Expr]
    span: SourceSpan
