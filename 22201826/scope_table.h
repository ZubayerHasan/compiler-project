#include "symbol_info.h"

class scope_table
{
private:
    int bucket_count;
    int unique_id;
    scope_table *parent_scope = NULL;
    vector<list<symbol_info *>> table;

    int hash_function(string name)
    {
        int sum = 0;
        for (int i = 0; i < name.length(); i++)
        {
            sum = sum + name[i];
        }
        return sum % bucket_count;
    }

public:
    scope_table();
    scope_table(int bucket_count, int unique_id, scope_table *parent_scope);
    scope_table *get_parent_scope();
    int get_unique_id();
    symbol_info *lookup_in_scope(symbol_info* symbol);
    bool insert_in_scope(symbol_info* symbol);
    bool delete_from_scope(symbol_info* symbol);
    void print_scope_table(ofstream& outlog);
    ~scope_table();

};

scope_table::scope_table()
{
    bucket_count = 10;
    unique_id = 0;
    parent_scope = NULL;
    table.resize(bucket_count);
}

scope_table::scope_table(int bucket_count, int unique_id, scope_table *parent_scope)
{
    this->bucket_count = bucket_count;
    this->unique_id = unique_id;
    this->parent_scope = parent_scope;
    table.resize(bucket_count);
}

scope_table *scope_table::get_parent_scope()
{
    return parent_scope;
}

int scope_table::get_unique_id()
{
    return unique_id;
}

symbol_info *scope_table::lookup_in_scope(symbol_info* symbol)
{
    int index = hash_function(symbol->get_name());

    for (auto it = table[index].begin(); it != table[index].end(); it++)
    {
        if ((*it)->get_name() == symbol->get_name())
        {
            return *it;
        }
    }
    return NULL;
}

bool scope_table::insert_in_scope(symbol_info* symbol)
{
    if (lookup_in_scope(symbol) != NULL)
    {
        return false;
    }
    int index = hash_function(symbol->get_name());
    table[index].push_back(symbol);
    return true;
}

bool scope_table::delete_from_scope(symbol_info* symbol)
{
    int index = hash_function(symbol->get_name());

    for (auto it = table[index].begin(); it != table[index].end(); it++)
    {
        if ((*it)->get_name() == symbol->get_name())
        {
            table[index].erase(it);
            return true;
        }
    }
    return false;
}

void scope_table::print_scope_table(ofstream& outlog)
{
    outlog << "ScopeTable # "+ to_string(unique_id) << endl;

    for (int i = 0; i < bucket_count; i++)
    {
        if (table[i].empty())
        {
            continue;
        }
        outlog << i << " --> " << endl;

        for (auto it = table[i].begin(); it != table[i].end(); it++)
        {
            symbol_info *s = *it;
            outlog << "< " << s->get_name() << " : " << s->get_type() << " >" << endl;

            if (s->get_symbol_kind() == "Function Definition")
            {
                outlog << "Function Definition" << endl;
                outlog << "Return Type: " << s->get_data_type() << endl;
                outlog << "Number of Parameters: " << s->get_param_count() << endl;
                outlog << "Parameter Details: ";

                vector<string> p_types = s->get_param_types();
                vector<string> p_names = s->get_param_names();
                for (int j = 0; j < p_types.size(); j++)
                {
                    if (j > 0)
                    {
                        outlog << ", ";
                    }
                    outlog << p_types[j];
                    if (p_names[j] != "")
                    {
                        outlog << " " << p_names[j];
                    }
                }
                outlog << endl;
            }
            else if (s->get_symbol_kind() == "Array")
            {
                outlog << "Array" << endl;
                outlog << "Type: " << s->get_data_type() << endl;
                outlog << "Size: " << s->get_array_size() << endl << endl;
            }
            else
            {
                outlog << "Variable" << endl;
                outlog << "Type: " << s->get_data_type() << endl << endl;
            }
        }
    }
    outlog << endl;
}


scope_table::~scope_table()
{
    for (int i = 0; i < bucket_count; i++)
    {
        for (auto it = table[i].begin(); it != table[i].end(); it++)
        {
            delete *it;
        }
        table[i].clear();
    }
    table.clear();
}



