%{

#include "symbol_table.h"

#define YYSTYPE symbol_info*

extern FILE *yyin;
int yyparse(void);
int yylex(void);
extern YYSTYPE yylval;

int lines = 1;
int error_count = 0;

ofstream outlog;
ofstream outerror;

symbol_table *sym_tbl;

vector<pair<string,int>> decl_vars;

vector<pair<string,string>> func_params;

vector<pair<string,string>> pending_params;

void report_error(string msg)
{
	outlog<<"At line no: "<<lines<<" "<<msg<<endl<<endl;
	outerror<<"At line no: "<<lines<<" "<<msg<<endl<<endl;
	error_count++;
}

bool is_invalid(string t)
{
	return t == "error" || t == "array" || t == "";
}

bool is_zero(string s)
{
	if(s.empty())
	{
		return false;
	}
	char *end;
	double val = strtod(s.c_str(), &end);
	if(*end != '\0')
	{
		return false;
	}
	return val == 0.0;
}

string arith_type(string a, string b)
{
	if(a == "float" || b == "float")
	{
		return "float";
	}
	return "int";
}

string check_operands(string a, string b)
{
	if(is_invalid(a) || is_invalid(b))
	{
		return "error";
	}
	if(a == "void" || b == "void")
	{
		report_error("void function called within expression");
		return "error";
	}
	return "ok";
}

void enter_new_scope()
{
	sym_tbl->enter_scope();
	outlog<<"New ScopeTable with ID "<<sym_tbl->get_current_scope_id()<<" created"<<endl<<endl;

	for(int i = 0; i < pending_params.size(); i++)
	{
		if(pending_params[i].second != "")
		{
			symbol_info *p = new symbol_info(pending_params[i].second, "ID");
			p->set_symbol_kind("Variable");
			p->set_data_type(pending_params[i].first);
			sym_tbl->insert(p);
		}
	}
	pending_params.clear();
}

void exit_current_scope()
{
	sym_tbl->print_all_scopes(outlog);
	int id = sym_tbl->get_current_scope_id();
	sym_tbl->exit_scope();
	outlog<<"Scopetable with ID "<<id<<" removed"<<endl<<endl;
}

void insert_function(string name, string return_type)
{
	symbol_info *f = new symbol_info(name, "ID");
	f->set_symbol_kind("Function Definition");
	f->set_data_type(return_type);
	for(int i = 0; i < func_params.size(); i++)
	{
		f->add_param(func_params[i].first, func_params[i].second);
	}
	if(!sym_tbl->insert(f))
	{
		report_error("Multiple declaration of function "+name);
		delete f;
	}

	pending_params = func_params;
	func_params.clear();
}

void check_param_name(string p_name, string f_name)
{
	for(int i = 0; i < func_params.size(); i++)
	{
		if(func_params[i].second != "" && func_params[i].second == p_name)
		{
			report_error("Multiple declaration of variable "+p_name+" in parameter of "+f_name);
			return;
		}
	}
}

void yyerror(char *s)
{
	outlog<<"At line "<<lines<<" "<<s<<endl<<endl;
	outerror<<"At line "<<lines<<" "<<s<<endl<<endl;
	error_count++;
}

%}

%token IF ELSE FOR WHILE DO BREAK INT CHAR FLOAT DOUBLE VOID RETURN SWITCH CASE DEFAULT CONTINUE PRINTLN ADDOP MULOP INCOP DECOP RELOP ASSIGNOP LOGICOP NOT LPAREN RPAREN LCURL RCURL LTHIRD RTHIRD COMMA SEMICOLON CONST_INT CONST_FLOAT ID

%nonassoc LOWER_THAN_ELSE
%nonassoc ELSE

%%

start : program
	{
		outlog<<"At line no: "<<lines<<" start : program "<<endl<<endl;
		outlog<<"Symbol Table"<<endl<<endl;

		sym_tbl->print_all_scopes(outlog);
	}
	;

program : program unit
	{
		outlog<<"At line no: "<<lines<<" program : program unit "<<endl<<endl;
		outlog<<$1->getname()+"\n"+$2->getname()<<endl<<endl;

		$$ = new symbol_info($1->getname()+"\n"+$2->getname(),"program");
	}
	| unit
	{
		outlog<<"At line no: "<<lines<<" program : unit "<<endl<<endl;
		outlog<<$1->getname()<<endl<<endl;

		$$ = new symbol_info($1->getname(),"program");
	}
	;

unit : variable_decl
	 {
		outlog<<"At line no: "<<lines<<" unit : variable_decl "<<endl<<endl;
		outlog<<$1->getname()<<endl<<endl;

		$$ = new symbol_info($1->getname(),"unit");
	 }
     | func_definition
     {
		outlog<<"At line no: "<<lines<<" unit : func_definition "<<endl<<endl;
		outlog<<$1->getname()<<endl<<endl;

		$$ = new symbol_info($1->getname(),"unit");
	 }
     ;

func_definition : type_specifier ID LPAREN param_list RPAREN { insert_function($2->getname(), $1->getname()); } compound_statement
		{
			outlog<<"At line no: "<<lines<<" func_definition : type_specifier ID LPAREN param_list RPAREN compound_statement "<<endl<<endl;
			outlog<<$1->getname()<<" "<<$2->getname()<<"("+$4->getname()+")\n"<<$7->getname()<<endl<<endl;

			$$ = new symbol_info($1->getname()+" "+$2->getname()+"("+$4->getname()+")\n"+$7->getname(),"func_def");
		}
		| type_specifier ID LPAREN RPAREN { insert_function($2->getname(), $1->getname()); } compound_statement
		{
			outlog<<"At line no: "<<lines<<" func_definition : type_specifier ID LPAREN RPAREN compound_statement "<<endl<<endl;
			outlog<<$1->getname()<<" "<<$2->getname()<<"()\n"<<$6->getname()<<endl<<endl;

			$$ = new symbol_info($1->getname()+" "+$2->getname()+"()\n"+$6->getname(),"func_def");
		}
 		;

param_list : param_list COMMA type_specifier ID
		{
			outlog<<"At line no: "<<lines<<" param_list : param_list COMMA type_specifier ID "<<endl<<endl;
			outlog<<$1->getname()<<","<<$3->getname()<<" "<<$4->getname()<<endl<<endl;

			$$ = new symbol_info($1->getname()+","+$3->getname()+" "+$4->getname(),"param_list");

			check_param_name($4->getname(), $-1->getname());
			func_params.push_back(make_pair($3->getname(), $4->getname()));
		}
		| param_list COMMA type_specifier
		{
			outlog<<"At line no: "<<lines<<" param_list : param_list COMMA type_specifier "<<endl<<endl;
			outlog<<$1->getname()<<","<<$3->getname()<<endl<<endl;

			$$ = new symbol_info($1->getname()+","+$3->getname(),"param_list");

			func_params.push_back(make_pair($3->getname(), ""));
		}
 		| type_specifier ID
 		{
			outlog<<"At line no: "<<lines<<" param_list : type_specifier ID "<<endl<<endl;
			outlog<<$1->getname()<<" "<<$2->getname()<<endl<<endl;

			$$ = new symbol_info($1->getname()+" "+$2->getname(),"param_list");

			func_params.clear();
			func_params.push_back(make_pair($1->getname(), $2->getname()));
		}
		| type_specifier
		{
			outlog<<"At line no: "<<lines<<" param_list : type_specifier "<<endl<<endl;
			outlog<<$1->getname()<<endl<<endl;

			$$ = new symbol_info($1->getname(),"param_list");

			func_params.clear();
			func_params.push_back(make_pair($1->getname(), ""));
		}
 		;

compound_statement : LCURL { enter_new_scope(); } statements RCURL
			{
 		    	outlog<<"At line no: "<<lines<<" compound_statement : LCURL statements RCURL "<<endl<<endl;
				outlog<<"{\n"+$3->getname()+"\n}"<<endl<<endl;

				$$ = new symbol_info("{\n"+$3->getname()+"\n}","comp_stmnt");

				exit_current_scope();
 		    }
 		    | LCURL { enter_new_scope(); } RCURL
 		    {
 		    	outlog<<"At line no: "<<lines<<" compound_statement : LCURL RCURL "<<endl<<endl;
				outlog<<"{\n}"<<endl<<endl;

				$$ = new symbol_info("{\n}","comp_stmnt");

				exit_current_scope();
 		    }
 		    ;

variable_decl : type_specifier declaration_list SEMICOLON
		 {
			outlog<<"At line no: "<<lines<<" variable_decl : type_specifier declaration_list SEMICOLON "<<endl<<endl;
			outlog<<$1->getname()<<" "<<$2->getname()<<";"<<endl<<endl;

			$$ = new symbol_info($1->getname()+" "+$2->getname()+";","var_dec");

			string var_type = $1->getname();
			if(var_type == "void")
			{
				report_error("variable type can not be void ");
				var_type = "error";
			}

			for(int i = 0; i < decl_vars.size(); i++)
			{
				symbol_info *v = new symbol_info(decl_vars[i].first, "ID");
				v->set_data_type(var_type);
				if(decl_vars[i].second > 0)
				{
					v->set_symbol_kind("Array");
					v->set_array_size(decl_vars[i].second);
				}
				else
				{
					v->set_symbol_kind("Variable");
				}
				if(!sym_tbl->insert(v))
				{
					report_error("Multiple declaration of variable "+decl_vars[i].first);
					delete v;
				}
			}
			decl_vars.clear();
		 }
 		 ;

type_specifier : INT
		{
			outlog<<"At line no: "<<lines<<" type_specifier : INT "<<endl<<endl;
			outlog<<"int"<<endl<<endl;

			$$ = new symbol_info("int","type");
	    }
 		| FLOAT
 		{
			outlog<<"At line no: "<<lines<<" type_specifier : FLOAT "<<endl<<endl;
			outlog<<"float"<<endl<<endl;

			$$ = new symbol_info("float","type");
	    }
 		| VOID
 		{
			outlog<<"At line no: "<<lines<<" type_specifier : VOID "<<endl<<endl;
			outlog<<"void"<<endl<<endl;

			$$ = new symbol_info("void","type");
	    }
		| CHAR
 		{
			outlog<<"At line no: "<<lines<<" type_specifier : CHAR "<<endl<<endl;
			outlog<<"char"<<endl<<endl;

			$$ = new symbol_info("char","type");
	    }
 		;

declaration_list : declaration_list COMMA ID
		  {
 		  	outlog<<"At line no: "<<lines<<" declaration_list : declaration_list COMMA ID "<<endl<<endl;
 		  	outlog<<$1->getname()+","<<$3->getname()<<endl<<endl;

			$$ = new symbol_info($1->getname()+","+$3->getname(),"decl_list");
			decl_vars.push_back(make_pair($3->getname(), 0));
 		  }
 		  | declaration_list COMMA ID LTHIRD CONST_INT RTHIRD
 		  {
 		  	outlog<<"At line no: "<<lines<<" declaration_list : declaration_list COMMA ID LTHIRD CONST_INT RTHIRD "<<endl<<endl;
 		  	outlog<<$1->getname()+","<<$3->getname()<<"["<<$5->getname()<<"]"<<endl<<endl;

			$$ = new symbol_info($1->getname()+","+$3->getname()+"["+$5->getname()+"]","decl_list");
			decl_vars.push_back(make_pair($3->getname(), stoi($5->getname())));
 		  }
 		  |ID
 		  {
 		  	outlog<<"At line no: "<<lines<<" declaration_list : ID "<<endl<<endl;
			outlog<<$1->getname()<<endl<<endl;

			$$ = new symbol_info($1->getname(),"decl_list");
			decl_vars.clear();
			decl_vars.push_back(make_pair($1->getname(), 0));
 		  }
 		  | ID LTHIRD CONST_INT RTHIRD
 		  {
 		  	outlog<<"At line no: "<<lines<<" declaration_list : ID LTHIRD CONST_INT RTHIRD "<<endl<<endl;
			outlog<<$1->getname()<<"["<<$3->getname()<<"]"<<endl<<endl;

			$$ = new symbol_info($1->getname()+"["+$3->getname()+"]","decl_list");
			decl_vars.clear();
			decl_vars.push_back(make_pair($1->getname(), stoi($3->getname())));
 		  }
 		  ;

statements : statement
	   {
	    	outlog<<"At line no: "<<lines<<" statements : statement "<<endl<<endl;
			outlog<<$1->getname()<<endl<<endl;

			$$ = new symbol_info($1->getname(),"stmnts");
	   }
	   | statements statement
	   {
	    	outlog<<"At line no: "<<lines<<" statements : statements statement "<<endl<<endl;
			outlog<<$1->getname()<<"\n"<<$2->getname()<<endl<<endl;

			$$ = new symbol_info($1->getname()+"\n"+$2->getname(),"stmnts");
	   }
	   ;

statement : variable_decl
	  {
	    	outlog<<"At line no: "<<lines<<" statement : variable_decl "<<endl<<endl;
			outlog<<$1->getname()<<endl<<endl;

			$$ = new symbol_info($1->getname(),"stmnt");
	  }
	  | func_definition
	  {
	  		outlog<<"At line no: "<<lines<<" statement : func_definition "<<endl<<endl;
            outlog<<$1->getname()<<endl<<endl;

            $$ = new symbol_info($1->getname(),"stmnt");
	  }
	  | expression_statement
	  {
	    	outlog<<"At line no: "<<lines<<" statement : expression_statement "<<endl<<endl;
			outlog<<$1->getname()<<endl<<endl;

			$$ = new symbol_info($1->getname(),"stmnt");
	  }
	  | compound_statement
	  {
	    	outlog<<"At line no: "<<lines<<" statement : compound_statement "<<endl<<endl;
			outlog<<$1->getname()<<endl<<endl;

			$$ = new symbol_info($1->getname(),"stmnt");
	  }
	  | FOR LPAREN expression_statement expression_statement expression RPAREN statement
	  {
	    	outlog<<"At line no: "<<lines<<" statement : FOR LPAREN expression_statement expression_statement expression RPAREN statement "<<endl<<endl;
			outlog<<"for("<<$3->getname()<<$4->getname()<<$5->getname()<<")\n"<<$7->getname()<<endl<<endl;

			$$ = new symbol_info("for("+$3->getname()+$4->getname()+$5->getname()+")\n"+$7->getname(),"stmnt");
	  }
	  | IF LPAREN expression RPAREN statement %prec LOWER_THAN_ELSE
	  {
	    	outlog<<"At line no: "<<lines<<" statement : IF LPAREN expression RPAREN statement "<<endl<<endl;
			outlog<<"if("<<$3->getname()<<")\n"<<$5->getname()<<endl<<endl;

			$$ = new symbol_info("if("+$3->getname()+")\n"+$5->getname(),"stmnt");
	  }
	  | IF LPAREN expression RPAREN statement ELSE statement
	  {
	    	outlog<<"At line no: "<<lines<<" statement : IF LPAREN expression RPAREN statement ELSE statement "<<endl<<endl;
			outlog<<"if("<<$3->getname()<<")\n"<<$5->getname()<<"\nelse\n"<<$7->getname()<<endl<<endl;

			$$ = new symbol_info("if("+$3->getname()+")\n"+$5->getname()+"\nelse\n"+$7->getname(),"stmnt");
	  }
	  | WHILE LPAREN expression RPAREN statement
	  {
	    	outlog<<"At line no: "<<lines<<" statement : WHILE LPAREN expression RPAREN statement "<<endl<<endl;
			outlog<<"while("<<$3->getname()<<")\n"<<$5->getname()<<endl<<endl;

			$$ = new symbol_info("while("+$3->getname()+")\n"+$5->getname(),"stmnt");
	  }
	  | PRINTLN LPAREN ID RPAREN SEMICOLON
	  {
	    	outlog<<"At line no: "<<lines<<" statement : PRINTLN LPAREN ID RPAREN SEMICOLON "<<endl<<endl;
			outlog<<"printf("<<$3->getname()<<");"<<endl<<endl;

			$$ = new symbol_info("printf("+$3->getname()+");","stmnt");

			if(sym_tbl->lookup($3) == NULL)
			{
				report_error("Undeclared variable "+$3->getname());
			}
	  }
	  | RETURN expression SEMICOLON
	  {
	    	outlog<<"At line no: "<<lines<<" statement : RETURN expression SEMICOLON "<<endl<<endl;
			outlog<<"return "<<$2->getname()<<";"<<endl<<endl;

			$$ = new symbol_info("return "+$2->getname()+";","stmnt");
	  }
	  ;

expression_statement : SEMICOLON
			{
				outlog<<"At line no: "<<lines<<" expression_statement : SEMICOLON "<<endl<<endl;
				outlog<<";"<<endl<<endl;

				$$ = new symbol_info(";","expr_stmt");
	        }
			| expression SEMICOLON
			{
				outlog<<"At line no: "<<lines<<" expression_statement : expression SEMICOLON "<<endl<<endl;
				outlog<<$1->getname()<<";"<<endl<<endl;

				$$ = new symbol_info($1->getname()+";","expr_stmt");
	        }
			;

variable : ID
      {
	    outlog<<"At line no: "<<lines<<" variable : ID "<<endl<<endl;
		outlog<<$1->getname()<<endl<<endl;

		$$ = new symbol_info($1->getname(),"varbl");

		symbol_info *s = sym_tbl->lookup($1);
		if(s == NULL)
		{
			report_error("Undeclared variable "+$1->getname());
			$$->set_data_type("error");
		}
		else if(s->get_symbol_kind() == "Array")
		{
			report_error("variable is of array type : "+$1->getname());
			$$->set_data_type("array");
		}
		else if(s->get_symbol_kind() == "Function Definition")
		{
			report_error("function name used as variable : "+$1->getname());
			$$->set_data_type("error");
		}
		else
		{
			$$->set_data_type(s->get_data_type());
		}
	 }
	 | ID LTHIRD expression RTHIRD
	 {
	 	outlog<<"At line no: "<<lines<<" variable : ID LTHIRD expression RTHIRD "<<endl<<endl;
		outlog<<$1->getname()<<"["<<$3->getname()<<"]"<<endl<<endl;

		$$ = new symbol_info($1->getname()+"["+$3->getname()+"]","varbl");

		symbol_info *s = sym_tbl->lookup($1);
		string index_type = $3->get_data_type();
		if(s == NULL)
		{
			report_error("Undeclared variable "+$1->getname());
			$$->set_data_type("error");
		}
		else if(s->get_symbol_kind() != "Array")
		{
			report_error("variable is not of array type : "+$1->getname());
			$$->set_data_type("error");
		}
		else
		{
			if(index_type == "void")
			{
				report_error("void function called within expression");
			}
			else if(!is_invalid(index_type) && index_type != "int")
			{
				report_error("array index is not of integer type : "+$1->getname());
			}
			$$->set_data_type(s->get_data_type());
		}
	 }
	 ;

expression : logic_expression
	   {
	    	outlog<<"At line no: "<<lines<<" expression : logic_expression "<<endl<<endl;
			outlog<<$1->getname()<<endl<<endl;

			$$ = new symbol_info($1->getname(),"expr");
			$$->set_data_type($1->get_data_type());
	   }
	   | variable ASSIGNOP logic_expression
	   {
	    	outlog<<"At line no: "<<lines<<" expression : variable ASSIGNOP logic_expression "<<endl<<endl;
			outlog<<$1->getname()<<"="<<$3->getname()<<endl<<endl;

			$$ = new symbol_info($1->getname()+"="+$3->getname(),"expr");

			string left = $1->get_data_type();
			string right = $3->get_data_type();
			if(is_invalid(left) || is_invalid(right))
			{
				$$->set_data_type("error");
			}
			else if(right == "void")
			{
				report_error("void function called within expression");
				$$->set_data_type("error");
			}
			else if(left == "int" && right == "float")
			{
				report_error("Warning: Assignment of float value into variable of integer type");
				$$->set_data_type(left);
			}
			else
			{
				$$->set_data_type(left);
			}
	   }
	   ;

logic_expression : rel_expression
	     {
	    	outlog<<"At line no: "<<lines<<" logic_expression : rel_expression "<<endl<<endl;
			outlog<<$1->getname()<<endl<<endl;

			$$ = new symbol_info($1->getname(),"lgc_expr");
			$$->set_data_type($1->get_data_type());
	     }
		 | rel_expression LOGICOP rel_expression
		 {
	    	outlog<<"At line no: "<<lines<<" logic_expression : rel_expression LOGICOP rel_expression "<<endl<<endl;
			outlog<<$1->getname()<<$2->getname()<<$3->getname()<<endl<<endl;

			$$ = new symbol_info($1->getname()+$2->getname()+$3->getname(),"lgc_expr");

			if(check_operands($1->get_data_type(), $3->get_data_type()) == "error")
			{
				$$->set_data_type("error");
			}
			else
			{
				$$->set_data_type("int");
			}
	     }
		 ;

rel_expression	: simple_expression
		{
	    	outlog<<"At line no: "<<lines<<" rel_expression : simple_expression "<<endl<<endl;
			outlog<<$1->getname()<<endl<<endl;

			$$ = new symbol_info($1->getname(),"rel_expr");
			$$->set_data_type($1->get_data_type());
	    }
		| simple_expression RELOP simple_expression
		{
	    	outlog<<"At line no: "<<lines<<" rel_expression : simple_expression RELOP simple_expression "<<endl<<endl;
			outlog<<$1->getname()<<$2->getname()<<$3->getname()<<endl<<endl;

			$$ = new symbol_info($1->getname()+$2->getname()+$3->getname(),"rel_expr");

			if(check_operands($1->get_data_type(), $3->get_data_type()) == "error")
			{
				$$->set_data_type("error");
			}
			else
			{
				$$->set_data_type("int");
			}
	    }
		;

simple_expression : term
          {
	    	outlog<<"At line no: "<<lines<<" simple_expression : term "<<endl<<endl;
			outlog<<$1->getname()<<endl<<endl;

			$$ = new symbol_info($1->getname(),"simp_expr");
			$$->set_data_type($1->get_data_type());
	      }
		  | simple_expression ADDOP term
		  {
	    	outlog<<"At line no: "<<lines<<" simple_expression : simple_expression ADDOP term "<<endl<<endl;
			outlog<<$1->getname()<<$2->getname()<<$3->getname()<<endl<<endl;

			$$ = new symbol_info($1->getname()+$2->getname()+$3->getname(),"simp_expr");

			if(check_operands($1->get_data_type(), $3->get_data_type()) == "error")
			{
				$$->set_data_type("error");
			}
			else
			{
				$$->set_data_type(arith_type($1->get_data_type(), $3->get_data_type()));
			}
	      }
		  ;

term :	unary_expression
     {
	    	outlog<<"At line no: "<<lines<<" term : unary_expression "<<endl<<endl;
			outlog<<$1->getname()<<endl<<endl;

			$$ = new symbol_info($1->getname(),"term");
			$$->set_data_type($1->get_data_type());
	 }
     |  term MULOP unary_expression
     {
	    	outlog<<"At line no: "<<lines<<" term : term MULOP unary_expression "<<endl<<endl;
			outlog<<$1->getname()<<$2->getname()<<$3->getname()<<endl<<endl;

			$$ = new symbol_info($1->getname()+$2->getname()+$3->getname(),"term");

			string left = $1->get_data_type();
			string right = $3->get_data_type();
			string op = $2->getname();

			if(check_operands(left, right) == "error")
			{
				$$->set_data_type("error");
			}
			else if(op == "%")
			{
				if(left != "int" || right != "int")
				{
					report_error("Modulus operator on non integer type");
					$$->set_data_type("error");
				}
				else
				{
					if(is_zero($3->getname()))
					{
						report_error("Modulus by Zero");
					}
					$$->set_data_type("int");
				}
			}
			else
			{
				if(op == "/" && is_zero($3->getname()))
				{
					report_error("Division by Zero");
				}
				$$->set_data_type(arith_type(left, right));
			}
	 }
     ;

unary_expression : ADDOP unary_expression
		 {
	    	outlog<<"At line no: "<<lines<<" unary_expression : ADDOP unary_expression "<<endl<<endl;
			outlog<<$1->getname()<<$2->getname()<<endl<<endl;

			$$ = new symbol_info($1->getname()+$2->getname(),"un_expr");

			string t = $2->get_data_type();
			if(is_invalid(t))
			{
				$$->set_data_type("error");
			}
			else if(t == "void")
			{
				report_error("void function called within expression");
				$$->set_data_type("error");
			}
			else
			{
				$$->set_data_type(t);
			}
	     }
		 | NOT unary_expression
		 {
	    	outlog<<"At line no: "<<lines<<" unary_expression : NOT unary_expression "<<endl<<endl;
			outlog<<"!"<<$2->getname()<<endl<<endl;

			$$ = new symbol_info("!"+$2->getname(),"un_expr");

			string t = $2->get_data_type();
			if(is_invalid(t))
			{
				$$->set_data_type("error");
			}
			else if(t == "void")
			{
				report_error("void function called within expression");
				$$->set_data_type("error");
			}
			else
			{
				$$->set_data_type("int");
			}
	     }
		 | factor_info
		 {
	    	outlog<<"At line no: "<<lines<<" unary_expression : factor_info "<<endl<<endl;
			outlog<<$1->getname()<<endl<<endl;

			$$ = new symbol_info($1->getname(),"un_expr");
			$$->set_data_type($1->get_data_type());
	     }
		 ;
factor_info : factor	{
	    outlog<<"At line no: "<<lines<<" factor_info : factor "<<endl<<endl;
		outlog<<$1->getname()<<endl<<endl;

		$$ = new symbol_info($1->getname(),"fctr_info");
		$$->set_data_type($1->get_data_type());
	}
	;
factor	: variable
    {
	    outlog<<"At line no: "<<lines<<" factor : variable "<<endl<<endl;
		outlog<<$1->getname()<<endl<<endl;

		$$ = new symbol_info($1->getname(),"fctr");
		$$->set_data_type($1->get_data_type());
	}
	| ID LPAREN argument_list RPAREN
	{
	    outlog<<"At line no: "<<lines<<" factor : ID LPAREN argument_list RPAREN "<<endl<<endl;
		outlog<<$1->getname()<<"("<<$3->getname()<<")"<<endl<<endl;

		$$ = new symbol_info($1->getname()+"("+$3->getname()+")","fctr");

		symbol_info *func = sym_tbl->lookup($1);
		if(func == NULL)
		{
			report_error("Undeclared function: "+$1->getname());
			$$->set_data_type("error");
		}
		else if(func->get_symbol_kind() != "Function Definition")
		{
			report_error("A function call cannot be made with non-function type identifier: "+$1->getname());
			$$->set_data_type("error");
		}
		else
		{
			vector<string> p_types = func->get_param_types();
			vector<string> a_types = $3->get_param_types();
			if(p_types.size() != a_types.size())
			{
				report_error("Inconsistencies in number of arguments in function call: "+$1->getname());
			}
			else
			{
				for(int i = 0; i < p_types.size(); i++)
				{
					if(a_types[i] == "error")
					{
						continue;
					}
					if(a_types[i] == "void")
					{
						report_error("void function called within expression");
					}
					else if(a_types[i] != p_types[i])
					{
						report_error("argument "+to_string(i+1)+" type mismatch in function call: "+$1->getname());
					}
				}
			}
			$$->set_data_type(func->get_data_type());
		}
	}
	| LPAREN expression RPAREN
	{
	   	outlog<<"At line no: "<<lines<<" factor : LPAREN expression RPAREN "<<endl<<endl;
		outlog<<"("<<$2->getname()<<")"<<endl<<endl;

		$$ = new symbol_info("("+$2->getname()+")","fctr");
		$$->set_data_type($2->get_data_type());
	}
	| CONST_INT
	{
	    outlog<<"At line no: "<<lines<<" factor : CONST_INT "<<endl<<endl;
		outlog<<$1->getname()<<endl<<endl;

		$$ = new symbol_info($1->getname(),"fctr");
		$$->set_data_type("int");
	}
	| CONST_FLOAT
	{
	    outlog<<"At line no: "<<lines<<" factor : CONST_FLOAT "<<endl<<endl;
		outlog<<$1->getname()<<endl<<endl;

		$$ = new symbol_info($1->getname(),"fctr");
		$$->set_data_type("float");
	}
	| variable INCOP
	{
	    outlog<<"At line no: "<<lines<<" factor : variable INCOP "<<endl<<endl;
		outlog<<$1->getname()<<"++"<<endl<<endl;

		$$ = new symbol_info($1->getname()+"++","fctr");
		$$->set_data_type(is_invalid($1->get_data_type()) ? "error" : $1->get_data_type());
	}
	| variable DECOP
	{
	    outlog<<"At line no: "<<lines<<" factor : variable DECOP "<<endl<<endl;
		outlog<<$1->getname()<<"--"<<endl<<endl;

		$$ = new symbol_info($1->getname()+"--","fctr");
		$$->set_data_type(is_invalid($1->get_data_type()) ? "error" : $1->get_data_type());
	}
	;

argument_list : arguments
			  {
					outlog<<"At line no: "<<lines<<" argument_list : arguments "<<endl<<endl;
					outlog<<$1->getname()<<endl<<endl;

					$$ = new symbol_info($1->getname(),"arg_list");
					vector<string> a_types = $1->get_param_types();
					for(int i = 0; i < a_types.size(); i++)
					{
						$$->add_param(a_types[i], "");
					}
			  }
			  |
			  {
					outlog<<"At line no: "<<lines<<" argument_list :  "<<endl<<endl;
					outlog<<""<<endl<<endl;

					$$ = new symbol_info("","arg_list");
			  }
			  ;

arguments : arguments COMMA logic_expression
		  {
				outlog<<"At line no: "<<lines<<" arguments : arguments COMMA logic_expression "<<endl<<endl;
				outlog<<$1->getname()<<","<<$3->getname()<<endl<<endl;

				$$ = new symbol_info($1->getname()+","+$3->getname(),"arg");
				vector<string> a_types = $1->get_param_types();
				for(int i = 0; i < a_types.size(); i++)
				{
					$$->add_param(a_types[i], "");
				}
				$$->add_param($3->get_data_type(), "");
		  }
	      | logic_expression
	      {
				outlog<<"At line no: "<<lines<<" arguments : logic_expression "<<endl<<endl;
				outlog<<$1->getname()<<endl<<endl;

				$$ = new symbol_info($1->getname(),"arg");
				$$->add_param($1->get_data_type(), "");
		  }
	      ;


%%

int main(int argc, char *argv[])
{
	if(argc != 2)
	{
		cout<<"Please input file name"<<endl;
		return 0;
	}
	yyin = fopen(argv[1], "r");
	outlog.open("22201826_log.txt", ios::trunc);
	outerror.open("22201826_error.txt", ios::trunc);

	if(yyin == NULL)
	{
		cout<<"Couldn't open file"<<endl;
		return 0;
	}

	sym_tbl = new symbol_table(10);
	enter_new_scope();

	yyparse();


	outlog<<endl<<"Total lines: "<<lines<<endl;
	outlog<<"Total errors: "<<error_count<<endl;
	outerror<<"Total errors: "<<error_count<<endl;

	delete sym_tbl;

	outlog.close();
	outerror.close();

	fclose(yyin);

	return 0;
}


