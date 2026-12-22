#include<bits/stdc++.h>
using namespace std;

class symbol_info
{
private:
    string name;
    string type;

    string symbol_kind;

    string data_type;

    vector<string> param_types;
    vector<string> param_names;

    int array_size;

public:
    symbol_info(string name, string type)
    {
        this->name = name;
        this->type = type;
        this->symbol_kind = "";
        this->data_type = "";
        this->array_size = 0;
    }
    string get_name()
    {
        return name;
    }

    string getname()
    {
        return name;
    }
    string get_type()
    {
        return type;
    }
    void set_name(string name)
    {
        this->name = name;
    }
    void set_type(string type)
    {
        this->type = type;
    }
    void set_symbol_kind(string kind)
    {
        this->symbol_kind = kind;
    }
    string get_symbol_kind()
    {
        return symbol_kind;
    }
    void set_data_type(string data_type)
    {
        this->data_type = data_type;
    }
    string get_data_type()
    {
        return data_type;
    }
    void set_array_size(int size)
    {
        this->array_size = size;
    }
    int get_array_size()
    {
        return array_size;
    }
    void add_param(string p_type, string p_name)
    {
        param_types.push_back(p_type);
        param_names.push_back(p_name);
    }
    int get_param_count()
    {
        return param_types.size();
    }
    vector<string> get_param_types()
    {
        return param_types;
    }
    vector<string> get_param_names()
    {
        return param_names;
    }

    
    ~symbol_info()
    {
        param_types.clear();
        param_names.clear();
    }
};



