#include "Luau/Parser.h"
#include "Luau/Ast.h"
#include "Luau/Compiler.h"
#include <iostream>
#include <iterator>
#include <map>
#include <set>
#include <regex>
#include <algorithm>
using namespace Luau;
using S = std::string;
static bool placeholder(const S& s) { static const std::regex r("(v(_u_)?_?[0-9]+|r[0-9]+|var_?[0-9]+|local_?[0-9]+|l_[0-9]+)"); return std::regex_match(s,r); }
static bool identifier(const S& s) { static const std::regex r("[A-Za-z_][A-Za-z0-9_]*"); return std::regex_match(s,r); }
static S nameOf(AstExpr* e) {
    if (!e) return {};
    if (auto c=e->as<AstExprCall>()) {
        if (auto m=c->func->as<AstExprIndexName>()) {
            S method=m->index.value;
            if ((method=="GetService" || method=="WaitForChild" || method=="FindFirstChild" || method=="FindFirstChildOfClass" || method=="new") && c->args.size>0) {
                if (auto arg=c->args.data[0]->as<AstExprConstantString>()) { S s(arg->value.data,arg->value.size); if(identifier(s)) return s; }
            }
            if (method=="GetChildren") return "children";
            if (method=="GetDescendants") return "descendants";
            if (method=="GetTextSize") return "textBounds";
            if (method=="GetFullName") return "fullName";
            if (method=="GetAttribute" && c->args.size>0) { if(auto arg=c->args.data[0]->as<AstExprConstantString>()) { S s(arg->value.data,arg->value.size); if(identifier(s)) return s; } }
            if (method=="split") return "segments";
            if (method=="concat") return "combinedText";
            if (method=="create") return "items";
            if (method=="clone" || method=="Clone") return "copy";
        }
    }
    if(auto m=e->as<AstExprIndexName>()) { S s=m->index.value; if(s=="Parent") return "parent"; if(s=="Text") return "text"; if(s=="AbsoluteSize") return "absoluteSize"; if(s=="Scale") return "scale"; if(identifier(s)) return s; }
    if(e->as<AstExprTable>()) return "items";
    if(e->as<AstExprConstantString>()) return "text";
    if(e->as<AstExprConstantBool>()) return "flag";
    if(auto u=e->as<AstExprUnary>()) { if(u->op==AstExprUnary::Op::Len) return "count"; }
    return {};
}
struct Binding { S proposed; std::vector<Location> uses; };
struct Visit : AstVisitor {
    std::map<AstLocal*,Binding> bindings;
    bool visit(AstType*) override { return true; }
    bool visit(AstStatLocal* s) override {
        if(!s->isExported && s->vars.size==s->values.size) for(size_t i=0;i<s->vars.size;i++) {
            auto* v=s->vars.data[i]; if(!v->isExported && placeholder(v->name.value)) bindings[v].proposed=nameOf(s->values.data[i]);
        }
        return true;
    }
    bool visit(AstExprLocal* e) override { bindings[e->local].uses.push_back(e->location); return true; }
};
static S compileChecked(const S& source,int opt) {
    CompileOptions options; options.debugLevel=0; options.optimizationLevel=opt;
    S b=compile(source,options); if(b.empty() || b[0]==0) throw std::runtime_error(b.empty()?"Empty compiler output":b.substr(1)); return b;
}
int main(int argc,char**argv) {
    try {
        S source; char ch; while(std::cin.get(ch)) { if(source.size()>=1024*1024) throw std::runtime_error("Source limit: 1 MiB"); source+=ch; }
        Allocator alloc; AstNameTable names(alloc); auto parsed=Parser::parse(source.data(),source.size(),names,alloc);
        if(!parsed.errors.empty()) throw std::runtime_error(parsed.errors[0].getMessage());
        S before0=compileChecked(source,0),before1=compileChecked(source,1);
        if(argc>1 && S(argv[1])=="validate") { std::cout<<"OK\n";return 0; }
        Visit visitor; parsed.root->visit(&visitor);
        std::set<S> used={"and","break","do","else","elseif","end","false","for","function","if","in","local","nil","not","or","repeat","return","then","true","until","while","continue","type","export","const"};
        std::regex ids("[A-Za-z_][A-Za-z0-9_]*"); for(std::sregex_iterator it(source.begin(),source.end(),ids),end;it!=end;++it) used.insert(it->str());
        std::vector<size_t> lines={0}; for(size_t i=0;i<source.size();i++) if(source[i]=='\n')lines.push_back(i+1);
        auto offset=[&](Position p){ if(p.line>=lines.size())throw std::runtime_error("Invalid AST location");size_t o=lines[p.line]+p.column;if(o>source.size())throw std::runtime_error("Invalid AST offset");return o; };
        struct Edit {size_t a,b; S text;}; std::vector<Edit> edits; size_t renamed=0;
        std::vector<AstLocal*> order; for(auto& [v,b]:visitor.bindings)if(!b.proposed.empty())order.push_back(v);
        std::sort(order.begin(),order.end(),[](auto a,auto b){return a->location.begin<b->location.begin;});
        for(auto* v:order) {
            auto& b=visitor.bindings[v]; S base=b.proposed; if(!identifier(base))continue; S candidate=base; unsigned n=2; while(used.count(candidate))candidate=base+std::to_string(n++);
            std::vector<Location> spans=b.uses;spans.push_back(v->location); std::vector<Edit> pending; bool valid=true;
            for(auto l:spans){size_t a=offset(l.begin),z=offset(l.end);if(z<a || source.substr(a,z-a)!=v->name.value){valid=false;break;}pending.push_back({a,z,candidate});}
            if(!valid)continue; used.insert(candidate);edits.insert(edits.end(),pending.begin(),pending.end());renamed++;
        }
        std::sort(edits.begin(),edits.end(),[](auto&a,auto&b){return a.a>b.a;});
        S result=source;size_t boundary=source.size();for(auto& e:edits){if(e.b>boundary)throw std::runtime_error("Overlapping edits");result.replace(e.a,e.b-e.a,e.text);boundary=e.a;}
        // Fail closed: only accept exact compiled bytecode equality at two optimization levels.
        if(compileChecked(result,0)!=before0 || compileChecked(result,1)!=before1){std::cerr<<"ROLLBACK: compiled bytecode changed\n";std::cout<<source;return 0;}
        std::cerr<<"VALIDATED: "<<renamed<<" bindings; "<<edits.size()<<" edits; bytecode identical at O0/O1, debug=0\n";
        std::cout<<result;return 0;
    }catch(const std::exception&e){std::cerr<<"ERROR: "<<e.what()<<"\n";return 2;}
}
