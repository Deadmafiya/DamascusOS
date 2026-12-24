"""Recursive-descent parser for KLang Stage-0."""

from __future__ import annotations

from .ast_nodes import (
    AssignStmt,
    BinaryExpr,
    BoolLit,
    BreakStmt,
    CallExpr,
    ContinueStmt,
    Decl,
    Expr,
    ExprStmt,
    ExternFnDecl,
    FnDecl,
    IfStmt,
    IntLit,
    LetStmt,
    Param,
    Program,
    ReturnStmt,
    SourceSpan,
    Stmt,
    StringLit,
    UnaryExpr,
    VarExpr,
    WhileStmt,
)
from .lexer import Token


class ParseError(Exception):
    def __init__(self, message: str, token: Token) -> None:
        super().__init__(f"{token.line}:{token.col}: parse error: {message}")
        self.token = token


class Parser:
    def __init__(self, tokens: list[Token]) -> None:
        self.tokens = tokens
        self.pos = 0

    def peek(self, offset: int = 0) -> Token:
        idx = self.pos + offset
        if idx >= len(self.tokens):
            return self.tokens[-1]
        return self.tokens[idx]

    def advance(self) -> Token:
        tok = self.tokens[self.pos]
        if self.pos < len(self.tokens) - 1:
            self.pos += 1
        return tok

    def match(self, *kinds: str) -> Token | None:
        if self.peek().kind in kinds:
            return self.advance()
        return None

    def expect(self, kind: str, message: str | None = None) -> Token:
        tok = self.peek()
        if tok.kind != kind:
            msg = message or f"expected {kind}, got {tok.kind} ({tok.value!r})"
            raise ParseError(msg, tok)
        return self.advance()

    def span(self, tok: Token) -> SourceSpan:
        return SourceSpan(tok.line, tok.col)

    def parse_program(self) -> Program:
        decls: list[Decl] = []
        while self.peek().kind != "EOF":
            decls.append(self.parse_decl())
        return Program(declarations=decls)

    def parse_decl(self) -> Decl:
        tok = self.peek()
        if tok.kind == "EXTERN":
            return self.parse_extern_fn()
        exported = False
        if tok.kind == "EXPORT":
            self.advance()
            exported = True
        if self.peek().kind == "FN":
            return self.parse_fn(exported=exported)
        raise ParseError(f"expected top-level declaration, got {tok.kind}", tok)

    def parse_params(self) -> list[Param]:
        self.expect("LPAREN")
        params: list[Param] = []
        if self.peek().kind != "RPAREN":
            while True:
                name_tok = self.expect("IDENT", "expected parameter name")
                self.expect("COLON")
                type_tok = self.expect("IDENT", "expected parameter type")
                params.append(Param(str(name_tok.value), str(type_tok.value), self.span(name_tok)))
                if not self.match("COMMA"):
                    break
        self.expect("RPAREN")
        return params

    def parse_return_type(self) -> str:
        if self.match("ARROW"):
            return str(self.expect("IDENT", "expected return type").value)
        return "void"

    def parse_extern_fn(self) -> ExternFnDecl:
        start = self.expect("EXTERN")
        self.expect("FN")
        name_tok = self.expect("IDENT", "expected function name")
        params = self.parse_params()
        ret_type = self.parse_return_type()
        self.expect("SEMI")
        return ExternFnDecl(str(name_tok.value), params, ret_type, self.span(start))

    def parse_fn(self, exported: bool) -> FnDecl:
        start = self.expect("FN")
        name_tok = self.expect("IDENT", "expected function name")
        params = self.parse_params()
        ret_type = self.parse_return_type()
        body = self.parse_block()
        return FnDecl(str(name_tok.value), params, ret_type, body, exported, self.span(start))

    def parse_block(self) -> list[Stmt]:
        self.expect("LBRACE")
        stmts: list[Stmt] = []
        while self.peek().kind not in ("RBRACE", "EOF"):
            stmts.append(self.parse_stmt())
        self.expect("RBRACE")
        return stmts

    def parse_stmt(self) -> Stmt:
        tok = self.peek()
        if tok.kind == "LET":
            self.advance()
            name_tok = self.expect("IDENT", "expected variable name")
            type_name = "u64"
            if self.match("COLON"):
                type_name = str(self.expect("IDENT", "expected variable type").value)
            self.expect("EQ")
            value = self.parse_expr()
            self.expect("SEMI")
            return LetStmt(str(name_tok.value), type_name, value, self.span(tok))

        if tok.kind == "IF":
            self.advance()
            cond = self.parse_expr()
            then_body = self.parse_block()
            else_body: list[Stmt] = []
            if self.match("ELSE"):
                if self.peek().kind == "IF":
                    else_body = [self.parse_stmt()]
                else:
                    else_body = self.parse_block()
            return IfStmt(cond, then_body, else_body, self.span(tok))

        if tok.kind == "WHILE":
            self.advance()
            cond = self.parse_expr()
            body = self.parse_block()
            return WhileStmt(cond, body, self.span(tok))

        if tok.kind == "RETURN":
            self.advance()
            if self.match("SEMI"):
                return ReturnStmt(None, self.span(tok))
            value = self.parse_expr()
            self.expect("SEMI")
            return ReturnStmt(value, self.span(tok))

        if tok.kind == "BREAK":
            self.advance()
            self.expect("SEMI")
            return BreakStmt(self.span(tok))

        if tok.kind == "CONTINUE":
            self.advance()
            self.expect("SEMI")
            return ContinueStmt(self.span(tok))

        if tok.kind == "IDENT" and self.peek(1).kind == "EQ":
            name_tok = self.advance()
            self.advance()  # '='
            value = self.parse_expr()
            self.expect("SEMI")
            return AssignStmt(str(name_tok.value), value, self.span(name_tok))

        expr = self.parse_expr()
        self.expect("SEMI")
        return ExprStmt(expr, self.span(tok))

    def parse_expr(self) -> Expr:
        return self.parse_logic_or()

    def parse_logic_or(self) -> Expr:
        expr = self.parse_logic_and()
        while tok := self.match("OROR"):
            right = self.parse_logic_and()
            expr = BinaryExpr("||", expr, right, self.span(tok))
        return expr

    def parse_logic_and(self) -> Expr:
        expr = self.parse_bit_or()
        while tok := self.match("ANDAND"):
            right = self.parse_bit_or()
            expr = BinaryExpr("&&", expr, right, self.span(tok))
        return expr

    def parse_bit_or(self) -> Expr:
        expr = self.parse_bit_xor()
        while tok := self.match("PIPE"):
            right = self.parse_bit_xor()
            expr = BinaryExpr("|", expr, right, self.span(tok))
        return expr

    def parse_bit_xor(self) -> Expr:
        expr = self.parse_bit_and()
        while tok := self.match("CARET"):
            right = self.parse_bit_and()
            expr = BinaryExpr("^", expr, right, self.span(tok))
        return expr

    def parse_bit_and(self) -> Expr:
        expr = self.parse_equality()
        while tok := self.match("AMP"):
            right = self.parse_equality()
            expr = BinaryExpr("&", expr, right, self.span(tok))
        return expr

    def parse_equality(self) -> Expr:
        expr = self.parse_relational()
        while tok := self.match("EQEQ", "NEQ"):
            right = self.parse_relational()
            expr = BinaryExpr(str(tok.value), expr, right, self.span(tok))
        return expr

    def parse_relational(self) -> Expr:
        expr = self.parse_shift()
        while tok := self.match("LT", "LTE", "GT", "GTE"):
            right = self.parse_shift()
            expr = BinaryExpr(str(tok.value), expr, right, self.span(tok))
        return expr

    def parse_shift(self) -> Expr:
        expr = self.parse_additive()
        while tok := self.match("SHL", "SHR"):
            right = self.parse_additive()
            expr = BinaryExpr(str(tok.value), expr, right, self.span(tok))
        return expr

    def parse_additive(self) -> Expr:
        expr = self.parse_multiplicative()
        while tok := self.match("PLUS", "MINUS"):
            right = self.parse_multiplicative()
            expr = BinaryExpr(str(tok.value), expr, right, self.span(tok))
        return expr

    def parse_multiplicative(self) -> Expr:
        expr = self.parse_unary()
        while tok := self.match("STAR", "SLASH", "PERCENT"):
            right = self.parse_unary()
            expr = BinaryExpr(str(tok.value), expr, right, self.span(tok))
        return expr

    def parse_unary(self) -> Expr:
        if tok := self.match("MINUS", "BANG", "TILDE"):
            return UnaryExpr(str(tok.value), self.parse_unary(), self.span(tok))
        return self.parse_primary()

    def parse_primary(self) -> Expr:
        tok = self.peek()
        if tok.kind == "INT":
            self.advance()
            return IntLit(int(tok.value), self.span(tok))
        if tok.kind == "TRUE":
            self.advance()
            return BoolLit(True, self.span(tok))
        if tok.kind == "FALSE":
            self.advance()
            return BoolLit(False, self.span(tok))
        if tok.kind == "STRING":
            self.advance()
            assert isinstance(tok.value, bytes)
            return StringLit(tok.value, self.span(tok))
        if tok.kind == "IDENT":
            self.advance()
            if self.match("LPAREN"):
                args: list[Expr] = []
                if self.peek().kind != "RPAREN":
                    while True:
                        args.append(self.parse_expr())
                        if not self.match("COMMA"):
                            break
                self.expect("RPAREN")
                return CallExpr(str(tok.value), args, self.span(tok))
            return VarExpr(str(tok.value), self.span(tok))
        if tok.kind == "LPAREN":
            self.advance()
            expr = self.parse_expr()
            self.expect("RPAREN")
            return expr
        raise ParseError(f"unexpected token {tok.kind} ({tok.value!r}) in expression", tok)
