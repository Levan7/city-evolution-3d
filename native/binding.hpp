// SPDX-License-Identifier: GPL-2.0-or-later
#pragma once
#include "gdextension_interface.h"
#include <algorithm>
#include <cstring>
#include <string>
#include <vector>
#include <stdexcept>
#include <type_traits>
namespace godot {
inline GDExtensionInterfaceGetProcAddress api;
inline GDExtensionClassLibraryPtr lib;
#define PROC(t,k) reinterpret_cast<GDExtensionInterface##t>(api(k))
#define VT(t) GDEXTENSION_VARIANT_TYPE_##t
struct Name {
    void* data;
    explicit Name(const char* s){ PROC(StringNameNewWithLatin1Chars,"string_name_new_with_latin1_chars")(&data,s,false); }
    ~Name(){PROC(VariantGetPtrDestructor,"variant_get_ptr_destructor")(VT(STRING_NAME))(&data);}
};
struct Vector2i {int x,y; Vector2i(int a=0,int b=0):x(a),y(b){} Vector2i min(Vector2i b)const{return {std::min(x,b.x),std::min(y,b.y)};} Vector2i max(Vector2i b)const{return {std::max(x,b.x),std::max(y,b.y)};} Vector2i operator+(Vector2i b)const{return {x+b.x,y+b.y};} Vector2i operator/(int n)const{return {x/n,y/n};}};
struct Rect2i {
    Vector2i position,size;
    Rect2i(int x=0,int y=0,int w=0,int h=0):position(x,y),size(w,h){}
    Vector2i get_end()const{return {position.x+size.x,position.y+size.y};}
    bool has_point(Vector2i p)const{return p.x>=position.x&&p.y>=position.y&&p.x<get_end().x&&p.y<get_end().y;}
    Rect2i intersection(Rect2i b)const{
        int x=std::max(position.x,b.position.x),y=std::max(position.y,b.position.y);
        return {x,y,std::max(0,std::min(get_end().x,b.get_end().x)-x),std::max(0,std::min(get_end().y,b.get_end().y)-y)};
    }
};
using String=std::string;
template<class T>struct Packed:std::vector<T>{
    void append(T v){this->push_back(v);}
    T* ptrw(){return this->data();}
};
using PackedStringArray=Packed<String>;
using PackedByteArray=Packed<uint8_t>;
using PackedInt32Array=Packed<int32_t>;
// Official Godot desktop builds use single-precision real_t. These plain
// buffers are copied directly into engine-owned packed vector arrays.
struct Float2 {float x,y;};
struct Float3 {float x,y,z;};
static_assert(sizeof(Float2)==2*sizeof(float) && sizeof(Float3)==3*sizeof(float));
using PackedVector2Array=Packed<Float2>;
using PackedVector3Array=Packed<Float3>;
inline void* internal(const void* p,GDExtensionVariantType type){
    if(PROC(VariantGetType,"variant_get_type")(p)!=type)throw std::runtime_error("Unexpected argument type");
    return PROC(GetVariantGetInternalPtrFunc,"variant_get_ptr_internal_getter")(type)(const_cast<void*>(p));
}
template<class T>T read(const void* p){
    if constexpr(std::is_same_v<T,String>){
        auto s=internal(p,VT(STRING));
        auto convert=PROC(StringToUtf8Chars,"string_to_utf8_chars");
        String result(convert(s,nullptr,0),' ');
        convert(s,result.data(),result.size());return result;
    } else if constexpr(std::is_same_v<T,Vector2i>)return *static_cast<T*>(internal(p,VT(VECTOR2I)));
    else if constexpr(std::is_same_v<T,Rect2i>)return *static_cast<T*>(internal(p,VT(RECT2I)));
    else if constexpr(std::is_same_v<T,bool>)return *static_cast<uint8_t*>(internal(p,VT(BOOL)))!=0;
    else if constexpr(std::is_integral_v<T>)return *static_cast<int64_t*>(internal(p,VT(INT)));
    else return T{};
}
struct V {
    alignas(8) unsigned char data[48];
    struct Empty{};
    explicit V(Empty){}
    V(){PROC(VariantNewNil,"variant_new_nil")(data);}
    explicit V(GDExtensionVariantType t){GDExtensionCallError err{};PROC(VariantConstruct,"variant_construct")(t,data,nullptr,0,&err);}
    V(const V& other){PROC(VariantNewCopy,"variant_new_copy")(data,other.data);}
    ~V(){PROC(VariantDestroy,"variant_destroy")(data);}
    void from(GDExtensionVariantType t,void* src){PROC(GetVariantFromTypeConstructor,"get_variant_from_type_constructor")(t)(data,src);}
    V(bool value){uint8_t b=value;from(VT(BOOL),&b);}
    V(Vector2i p){from(VT(VECTOR2I),&p);}
    template<class T,std::enable_if_t<std::is_integral_v<T>||std::is_enum_v<T>,int> =0>V(T x){int64_t a=x;from(VT(INT),&a);}
    V(double x){from(VT(FLOAT),&x);}
    V(const char* s){
        void* raw;PROC(StringNewWithUtf8Chars,"string_new_with_utf8_chars")(&raw,s);
        from(VT(STRING),&raw);PROC(VariantGetPtrDestructor,"variant_get_ptr_destructor")(VT(STRING))(&raw);
    }
    V(const String& s):V(s.c_str()){}
    V call(const char* fn,const V* arg=nullptr)const{
        Name name(fn);GDExtensionCallError err{}; V out(Empty{});
        const void* a=arg?arg->data:nullptr;
        PROC(VariantCall,"variant_call")(const_cast<unsigned char*>(data),&name,&a,arg?1:0,out.data,&err);
        return out;
    }
    void append(const V& v){call("append",&v);}
    V(const PackedStringArray& a):V(VT(PACKED_STRING_ARRAY)){for(auto& s:a) append(s);}
    V(const PackedVector2Array& a):V(VT(PACKED_VECTOR2_ARRAY)){
        if(a.empty())return;
        V n(a.size());call("resize",&n);
        auto ptr=PROC(PackedVector2ArrayOperatorIndex,"packed_vector2_array_operator_index")(internal(data,VT(PACKED_VECTOR2_ARRAY)),0);
        std::memcpy(ptr,a.data(),a.size()*sizeof(Float2));
    }
    V(const PackedVector3Array& a):V(VT(PACKED_VECTOR3_ARRAY)){
        if(a.empty())return;
        V n(a.size());call("resize",&n);
        auto ptr=PROC(PackedVector3ArrayOperatorIndex,"packed_vector3_array_operator_index")(internal(data,VT(PACKED_VECTOR3_ARRAY)),0);
        std::memcpy(ptr,a.data(),a.size()*sizeof(Float3));
    }
    V(const PackedInt32Array& a):V(VT(PACKED_INT32_ARRAY)){
        if(a.empty())return;
        V n(a.size());call("resize",&n);
        auto ptr=PROC(PackedInt32ArrayOperatorIndex,"packed_int32_array_operator_index")(internal(data,VT(PACKED_INT32_ARRAY)),0);
        std::copy(a.begin(),a.end(),ptr);
    }
    V(const PackedByteArray& a):V(VT(PACKED_BYTE_ARRAY)){
        if(a.empty())return;
        V n(a.size());call("resize",&n);
        auto ptr=PROC(PackedByteArrayOperatorIndex,"packed_byte_array_operator_index")(internal(data,VT(PACKED_BYTE_ARRAY)),0);
        std::copy(a.begin(),a.end(),ptr);
    }
};
template<class T>T unpack(const void* p){
    if constexpr(std::is_same_v<T,PackedStringArray>||std::is_same_v<T,PackedInt32Array>){
        V array(V::Empty{});PROC(VariantNewCopy,"variant_new_copy")(array.data,p);
        T out;int count=read<int>(array.call("size").data);
        for(int i=0;i<count;i++){
            V val(V::Empty{});uint8_t valid=0,oob=0;
            PROC(VariantGetIndexed,"variant_get_indexed")(p,i,val.data,&valid,&oob);
            out.append(read<typename T::value_type>(val.data));
        }return out;
    }else return read<T>(p);
}
struct Dictionary:V{
    Dictionary():V(VT(DICTIONARY)){}
    struct Setter{
        Dictionary& d;const char* key;
        void operator=(const V& val){V k(key);uint8_t ok;PROC(VariantSet,"variant_set")(d.data,k.data,val.data,&ok);}
    };
    Setter operator[](const char* k){return {*this,k};}
    bool operator[](const char* k)const{V key(k),out(Empty{});uint8_t ok;PROC(VariantGet,"variant_get")(data,key.data,out.data,&ok);return ok&&read<bool>(out.data);}
    bool is_empty()const{return read<bool>(call("is_empty").data);}
};
struct Array:V{Array():V(VT(ARRAY)){}};
struct RefCounted{};
#define GDCLASS(a,b)
#define D_METHOD(key,...) key
#define DEFVAL(x) x
struct ClassDB {
    template<class R,class C,class... Args,size_t... I>
    static V run(C* c,R(C::*m)(Args...),const void*const* args,std::index_sequence<I...>){
        if constexpr(std::is_void_v<R>){(c->*m)(unpack<std::decay_t<Args>>(args[I])...);return V();}
        else return V((c->*m)(unpack<std::decay_t<Args>>(args[I])...));
    }
    template<class R,class C,class... Args,size_t... I>
    static V run(C* c,R(C::*m)(Args...)const,const void*const* args,std::index_sequence<I...>){
        return V((c->*m)(unpack<std::decay_t<Args>>(args[I])...));
    }
    template<auto method,class C,class R,class... Args>
    static void bind(const char* key,R(C::*)(Args...)){
        register_fn<method,C,sizeof...(Args)>(key);
    }
    template<auto method,class C,class R,class... Args>
    static void bind(const char* key,R(C::*)(Args...)const){
        register_fn<method,C,sizeof...(Args)>(key);
    }
    template<auto method,class C,size_t N>static void register_fn(const char* key){
        Name cls("CityEvolutionEngine"),name(key),empty("");
        GDExtensionClassMethodInfo m{};m.name=&name;
        m.method_flags=GDEXTENSION_METHOD_FLAG_NORMAL|GDEXTENSION_METHOD_FLAG_VARARG;
        GDExtensionPropertyInfo result{};result.name=&empty;result.class_name=&empty;result.usage=131072;
        void* hint=nullptr;result.hint_string=&hint;
        m.has_return_value=true;m.return_value_info=&result;
        m.call_func=[](void*,void* instance,const void*const* args,GDExtensionInt n,void* ret,GDExtensionCallError* err){
            if(n!=N){err->error=n<N?GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS:GDEXTENSION_CALL_ERROR_TOO_MANY_ARGUMENTS;err->expected=N;return;}
            try{
                V v=run(static_cast<C*>(instance),method,args,std::make_index_sequence<N>{});
                PROC(VariantDestroy,"variant_destroy")(ret);
                PROC(VariantNewCopy,"variant_new_copy")(ret,v.data);
                err->error=GDEXTENSION_CALL_OK;
            }catch(const std::exception&){err->error=GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;}
        };
        PROC(ClassdbRegisterExtensionClassMethod,"classdb_register_extension_class_method")(lib,&cls,&m);
    }
};
}
