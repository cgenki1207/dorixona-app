const { useState, useEffect, useMemo } = React;

const API_URL = "/api";

const numberToWordsUz = (amount, withCurrency = true) => {
    const ones = ["", "bir", "ikki", "uch", "to'rt", "besh", "olti", "yetti", "sakkiz", "to'qqiz"];
    const tens = ["", "o'n", "yigirma", "o'ttiz", "qirq", "ellik", "oltmish", "yetmish", "sakson", "to'qson"];
    
    if (amount === 0) return "nol";
    
    const groupToText = (num) => {
        let res = "";
        const h = Math.floor(num / 100);
        const t = Math.floor((num % 100) / 10);
        const o = num % 10;
        if (h > 0) res += ones[h] + " yuz ";
        if (t > 0) res += tens[t] + " ";
        if (o > 0) res += ones[o] + " ";
        return res.trim();
    };

    const millions = Math.floor(amount / 1000000);
    const thousands = Math.floor((amount % 1000000) / 1000);
    const remain = amount % 1000;
    
    let parts = [];
    if (millions > 0) parts.push(groupToText(millions) + " million");
    if (thousands > 0) parts.push(groupToText(thousands) + " ming");
    if (remain > 0) parts.push(groupToText(remain));
    
    const text = parts.join(" ").trim();
    if (!withCurrency) return text;
    return text.charAt(0).toUpperCase() + text.slice(1) + " so'm";
};

// --- Shared Components ---

const Sidebar = ({ view, setView }) => {
    useEffect(() => {
        if (window.lucide) window.lucide.createIcons();
    }, [view]);

    return (
        <div className="sidebar">
            <div className="logo">
                <i data-lucide="capsule"></i>
                <span>DORIXONA</span>
            </div>
            <ul className="nav-links">
                <li className={`nav-item ${view === 'dashboard' ? 'active' : ''}`} onClick={() => setView('dashboard')}>
                    <i data-lucide="layout-dashboard"></i> Bosh sahifa
                </li>
                <li className={`nav-item ${view === 'inventory' ? 'active' : ''}`} onClick={() => setView('inventory')}>
                    <i data-lucide="package"></i> Ombordagi mahsulotlar
                </li>
                <li className={`nav-item ${view === 'departments' ? 'active' : ''}`} onClick={() => setView('departments')}>
                    <i data-lucide="building"></i> Bo'limlar
                </li>
                <li className={`nav-item ${view === 'stock_in' ? 'active' : ''}`} onClick={() => setView('stock_in')}>
                    <i data-lucide="plus-circle"></i> Kirim (Stock In)
                </li>
                <li className={`nav-item ${view === 'stock_out' ? 'active' : ''}`} onClick={() => setView('stock_out')}>
                    <i data-lucide="minus-circle"></i> Chiqim (Stock Out)
                </li>
                <li className={`nav-item ${view === 'units' ? 'active' : ''}`} onClick={() => setView('units')}>
                    <i data-lucide="list"></i> O'lchov birliklari
                </li>
                <li className={`nav-item ${view === 'reports' ? 'active' : ''}`} onClick={() => setView('reports')}>
                    <i data-lucide="file-text"></i> Hisobotlar
                </li>
            </ul>
        </div>
    );
};

const Departments = ({ departments, setView, setSelectedDepartmentId, fetchData, showToast }) => {
    const [name, setName] = useState('');
    const [search, setSearch] = useState('');

    const handleAdd = async (e) => {
        e.preventDefault();
        const res = await fetch(`${API_URL}/departments`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ name })
        });
        if (res.ok) { setName(''); fetchData(); showToast("Bo'lim qo'shildi"); }
        else { const d = await res.json(); showToast(d.detail || "Xatolik", "error"); }
    };

    const handleDelete = async (id) => {
        if (!confirm("O'chirilsinmi?")) return;
        const res = await fetch(`${API_URL}/departments/${id}`, { method: 'DELETE' });
        if (res.ok) { fetchData(); showToast("O'chirildi"); }
        else { const d = await res.json(); showToast(d.detail || "Xatolik", "error"); }
    };

    return (
        <div className="view-container">
            <div className="header"><div className="title-group"><h1>Bo'limlar</h1><p>Bo'limlarni boshqarish</p></div></div>
            <div className="grid-2">
                <div className="card">
                    <div className="card-header"><h2>Yangi bo'lim</h2></div>
                    <form onSubmit={handleAdd} style={{padding:'1rem'}}>
                        <input value={name} onChange={e=>setName(e.target.value)} placeholder="Nomi" required />
                        <button type="submit" className="btn btn-primary" style={{marginTop:'1rem', width:'100%'}}>Qo'shish</button>
                    </form>
                </div>
                <div className="card">
                    <div className="card-header"><input placeholder="Qidirish..." value={search} onChange={e=>setSearch(e.target.value)} style={{width:'100%'}}/></div>
                    <div className="table-container">
                        <table>
                            <thead><tr><th>T/R</th><th>Nomi</th><th>Amal</th></tr></thead>
                            <tbody>
                                {departments.filter(d=>d.name.toLowerCase().includes(search.toLowerCase())).map((d,i)=>(
                                    <tr key={d.id}>
                                        <td>{i+1}</td>
                                        <td onClick={()=>{setSelectedDepartmentId(d.id); setView('department_detail');}} style={{color:'var(--primary)', cursor:'pointer', fontWeight:600}}>{d.name}</td>
                                        <td><button type="button" onClick={() => handleDelete(d.id)} className="btn btn-outline" style={{color:'var(--red)'}}>O'chirish</button></td>
                                    </tr>
                                ))}
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>
        </div>
    );
};

const DepartmentDetail = ({ departmentId, departments, setView, backView, setSelectedStockOutId, showToast }) => {
    const [summary, setSummary] = useState(null);
    const [loading, setLoading] = useState(false);
    
    const dep = departments ? departments.find(d => d.id == departmentId) : null;

    useEffect(() => {
        const load = async () => {
            setLoading(true);
            try {
                const res = await fetch(`${API_URL}/departments/${departmentId}/summary`);
                if (res.ok) setSummary(await res.json());
            } catch (err) { showToast("Yuklashda xatolik", "error"); }
            setLoading(false);
        };
        if (departmentId) load();
    }, [departmentId]);

    if (loading) return <div>Yuklanmoqda...</div>;
    if (!dep) return (
        <div className="view-container">
            <button onClick={()=>setView(backView || 'departments')} className="btn btn-outline" style={{marginBottom:'1rem'}}>← Orqaga</button>
            <div>Bo'lim topilmadi</div>
        </div>
    );

    return (
        <div className="view-container">
            <div className="header">
                <button onClick={()=>setView(backView || 'departments')} className="btn btn-outline" style={{marginBottom:'1rem'}}>← Orqaga</button>
                <h1>{dep.name}</h1>
                <p>Bo'lim haqida ma'lumotlar</p>
            </div>
            <div className="stat-card" style={{maxWidth:'300px', marginBottom:'2rem'}}>
                <span className="label">Jami chiqim summasi</span>
                <span className="value">{(summary?.total_spent || 0).toLocaleString()} so'm</span>
            </div>
            <div className="card">
                <div className="card-header"><h2>Chiqimlar tarixi</h2></div>
                <div className="table-container">
                    <table>
                        <thead><tr><th>Hujjat №</th><th>Sana</th><th>Summa</th></tr></thead>
                        <tbody>
                            {summary?.history?.map(h => (
                                <tr key={h.id}>
                                    <td 
                                        onClick={()=>{setSelectedStockOutId(h.id); setView('stock_out_detail');}} 
                                        style={{color:'var(--primary)', fontWeight:600, cursor:'pointer'}}
                                    >
                                        #{h.doc_number}
                                    </td>
                                    <td>{h.date}</td>
                                    <td>{h.total_amount.toLocaleString()} so'm</td>
                                </tr>
                            ))}
                        </tbody>
                    </table>
                </div>
            </div>
        </div>
    );
};

const StockOutDetail = ({ stockOutId, setView, backView, showToast }) => {
    const [data, setData] = useState(null);
    const [loading, setLoading] = useState(false);

    useEffect(() => {
        const load = async () => {
            setLoading(true);
            try {
                const res = await fetch(`${API_URL}/stock-out/${stockOutId}`);
                if (res.ok) setData(await res.json());
            } catch (err) { showToast("Yuklashda xatolik", "error"); }
            setLoading(false);
        };
        if (stockOutId) load();
    }, [stockOutId]);

    if (!data) return <div>Yuklanmoqda...</div>;

    return (
        <div className="view-container">
            <div className="header">
                <button onClick={()=>setView(backView)} className="btn btn-outline" style={{marginBottom:'1rem'}}>← Orqaga</button>
                <h1>Talabnoma № {data.header.doc_number}</h1>
                <p>{data.header.department_name} bo'limiga chiqim | Sana: {data.header.date}</p>
            </div>
            
            <div className="card">
                <div className="table-container">
                    <table>
                        <thead>
                            <tr><th>№</th><th>Mahsulot</th><th>Talab</th><th>Berildi</th><th>Birlik</th><th>Narx</th><th>Jami (son)</th><th>Jami (yozuvda)</th></tr>
                        </thead>
                        <tbody>
                            {data.items.map((it, i) => {
                                const is_big = !!it.is_big_unit;
                                const conv = it.used_conversion_rate || 1;
                                const unit_name = is_big ? it.big_unit_name : it.small_unit_name;
                                const given_qty_display = is_big ? (it.given_qty / conv) : it.given_qty;
                                const price_display = is_big ? (it.price_at_sale * conv) : it.price_at_sale;

                                return (
                                    <tr key={i}>
                                        <td>{i+1}</td>
                                        <td>{it.product_name}</td>
                                        <td>{it.requested_qty}</td>
                                        <td style={{fontWeight:600}}>{given_qty_display % 1 === 0 ? given_qty_display : given_qty_display.toFixed(2)}</td>
                                        <td>{unit_name}</td>
                                        <td>{price_display?.toLocaleString()}</td>
                                        <td style={{fontWeight:600}}>{it.total_price.toLocaleString()}</td>
                                        <td style={{fontSize: '0.8rem', fontStyle: 'italic'}}>{numberToWordsUz(Math.round(it.total_price))}</td>
                                    </tr>
                                );
                            })}
                        </tbody>
                        <tfoot>
                            <tr>
                                <td colSpan="6" style={{textAlign:'right', fontWeight:700}}>JAMI:</td>
                                <td style={{fontWeight:700, color:'var(--primary)'}}>
                                    {data.header.total_amount.toLocaleString()} ({numberToWordsUz(Math.round(data.header.total_amount))})
                                </td>
                            </tr>
                        </tfoot>
                    </table>
                </div>
            </div>
        </div>
    );
};

const Dashboard = ({ stats, fetchData, expMonths, setExpMonths, setView, setSelectedProductId }) => {
    const handleViewProduct = async (id) => {
        // Ensure we have the latest products list before navigating
        await fetchData();
        setSelectedProductId(id);
        setView('product_detail');
    };

    return (
        <div className="view-container">
            <div className="header">
                <div className="title-group">
                    <h1>Dashboard</h1>
                    <p>Umumiy holat va statistikalar</p>
                </div>
            </div>
            
            <div className="stats-grid">
                <div className="stat-card">
                    <span className="label">Jami mahsulotlar</span>
                    <span className="value">{stats?.products_count || 0} ta</span>
                </div>
                <div className="stat-card">
                    <span className="label">Ombordagi jami qiymat</span>
                    <span className="value">{(stats?.total_inventory_value || 0).toLocaleString()} so'm</span>
                </div>
                <div className="stat-card">
                    <span className="label">Kam qoldiq / Muddati yaqin</span>
                    <span className="value" style={{color: (stats?.low_stock_items?.length > 0 || stats?.expiring_items?.length > 0) ? 'var(--red)' : 'var(--text-main)'}}>
                        {stats?.low_stock_items?.length || 0} / {stats?.expiring_items?.length || 0} ta
                    </span>
                </div>
            </div>

            <div className="grid-2" style={{marginTop: '2rem', display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '2rem'}}>
                <div className="card">
                    <div className="card-header">
                        <h2>Kam qolgan mahsulotlar</h2>
                    </div>
                    <div className="table-container">
                        <table>
                            <thead>
                                <tr><th>Mahsulot nomi</th><th>Qoldiq</th></tr>
                            </thead>
                            <tbody>
                                {stats?.low_stock_items?.map((item, idx) => (
                                    <tr key={idx}>
                                        <td 
                                            onClick={() => handleViewProduct(item.id)} 
                                            style={{cursor: 'pointer', color: 'var(--primary)', fontWeight: 600}}
                                        >
                                            {item.name}
                                        </td>
                                        <td><span className="badge badge-low">{item.current_quantity} {item.unit_name || 'ta'}</span></td>
                                    </tr>
                                ))}
                            </tbody>
                        </table>
                    </div>
                </div>

                <div className="card">
                    <div className="card-header" style={{flexDirection: 'column', alignItems: 'flex-start', gap: '0.5rem'}}>
                        <div style={{display: 'flex', justifyContent: 'space-between', width: '100%'}}>
                            <h2>Muddati yaqinlashganlar</h2>
                            <select 
                                value={expMonths} 
                                onChange={e => setExpMonths(parseInt(e.target.value))}
                                style={{padding: '0.25rem', borderRadius: '4px', border: '1px solid var(--border)'}}
                            >
                                <option value="1">1 oylik</option>
                                <option value="2">2 oylik</option>
                                <option value="3">3 oylik</option>
                                <option value="6">6 oylik</option>
                            </select>
                        </div>
                    </div>
                    <div className="table-container">
                        <table>
                            <thead>
                                <tr><th>Mahsulot</th><th>Muddati</th><th>Qoldiq</th></tr>
                            </thead>
                            <tbody>
                                {stats?.expiring_items?.map((item, idx) => (
                                    <tr key={idx}>
                                        <td 
                                            onClick={() => handleViewProduct(item.product_id)} 
                                            style={{cursor: 'pointer', color: 'var(--primary)', fontWeight: 600}}
                                        >
                                            {item.name}
                                        </td>
                                        <td style={{color: 'var(--red)', fontWeight: 600}}>{item.expiration_date}</td>
                                        <td>{item.remaining_quantity} {item.unit_name}</td>
                                    </tr>
                                ))}
                                {(!stats?.expiring_items || stats.expiring_items.length === 0) && (
                                    <tr><td colSpan="3" style={{textAlign: 'center', padding: '1rem'}}>Muddati yaqin mahsulotlar yo'q</td></tr>
                                )}
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>
        </div>
    );
};

const Inventory = ({ products, setView, setSelectedProductId, deleteProduct }) => {
    const [search, setSearch] = useState('');
    const filtered = products.filter(p => p.name.toLowerCase().includes(search.toLowerCase()));

    return (
        <div className="view-container">
            <div className="header">
                <div className="title-group">
                    <h1>Mahsulotlar ro'yxati</h1>
                    <p>Ombordagi barcha dorilar va qoldiqlar</p>
                </div>
            </div>

            <div className="card">
                <div className="card-header">
                    <div className="search-box">
                        <i data-lucide="search"></i>
                        <input 
                            type="text" 
                            placeholder="Dori nomi bo'yicha qidirish..." 
                            value={search}
                            onChange={(e) => setSearch(e.target.value)}
                        />
                    </div>
                    <button className="btn btn-primary" onClick={() => setView('stock_in')}>
                        <i data-lucide="plus"></i> Yangi dori qo'shish
                    </button>
                </div>
                <div className="table-container">
                    <table>
                        <thead>
                            <tr>
                                <th>T/R</th>
                                <th>Nomi</th>
                                <th>Katta birlik</th>
                                <th>Kichik birlik</th>
                                <th>Oxirgi koef.</th>
                                <th>Jami qoldiq</th>
                                <th>Amal</th>
                            </tr>
                        </thead>
                        <tbody>
                            {filtered.map((p, idx) => (
                                <tr key={p.id}>
                                    <td>{idx + 1}</td>
                                    <td 
                                        style={{fontWeight: 600, color: 'var(--primary)', cursor: 'pointer'}} 
                                        onClick={() => {
                                            setSelectedProductId(p.id);
                                            setView('product_detail');
                                        }}
                                    >
                                        {p.name}
                                    </td>
                                    <td>{p.big_unit_name}</td>
                                    <td>{p.small_unit_name}</td>
                                    <td>
                                        {p.last_conversion_rate > 1 ? (
                                            <span className="badge badge-ok">1:{p.last_conversion_rate}</span>
                                        ) : (
                                            <span style={{opacity:0.5}}>—</span>
                                        )}
                                    </td>
                                    <td style={{fontWeight: 600}}>
                                        {p.current_quantity} {p.small_unit_name}
                                    </td>
                                    <td>
                                        <button type="button" className="btn btn-outline" style={{padding: '0.4rem', color: 'var(--red)', borderColor: 'rgba(239, 68, 68, 0.2)'}} onClick={(e) => { e.stopPropagation(); deleteProduct(p.id); }} title="O'chirish">
                                            <i data-lucide="trash-2"></i>
                                        </button>
                                    </td>
                                </tr>
                            ))}
                        </tbody>
                    </table>
                </div>
            </div>
        </div>
    );
};

const StockIn = ({ products, units, fetchData, setView, showToast }) => {
    const [formData, setFormData] = useState({
        name: '',
        small_unit_id: '',
        unit_id: '', // Single unit selector
        conversion_rate: '',
        quantity: '',
        price_per_unit: '',
        expiration_date: ''
    });
    const [isNewProduct, setIsNewProduct] = useState(true);
    const [searchQuery, setSearchQuery] = useState('');
    const [selectedProduct, setSelectedProduct] = useState(null);

    const handleSelectExistingProduct = (productName) => {
        const p = products.find(pr => pr.name === productName);
        if (p) {
            setSelectedProduct(p);
            setFormData({
                ...formData, 
                name: p.name,
                unit_id: p.big_unit_id || p.small_unit_id,
                small_unit_id: p.small_unit_id,
                conversion_rate: p.last_conversion_rate > 1 ? p.last_conversion_rate : ''
            });
        }
    };

    const handleAddProduct = async (e) => {
        e.preventDefault();
        const selectedUnit = units.find(u => u.id == formData.unit_id);
        const isBigUnit = selectedUnit ? !selectedUnit.is_small : true;
        const convRate = isBigUnit ? (parseFloat(formData.conversion_rate) || 1) : 1;

        if (!formData.name?.trim() && isNewProduct) {
            showToast("Mahsulot nomini kiriting", "error");
            return;
        }
        if (!formData.unit_id) {
            showToast("Birlikni tanlang", "error");
            return;
        }
        if (isBigUnit && !formData.small_unit_id) {
            showToast("Kichik birlikni tanlang", "error");
            return;
        }
        if (!isNewProduct && !selectedProduct?.id) {
            showToast("Mavjud mahsulotni tanlang", "error");
            return;
        }

        try {
            let productId = null;
            if (isNewProduct) {
                const res = await fetch(`${API_URL}/products`, {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify({
                        name: formData.name,
                        big_unit_id: isBigUnit ? parseInt(formData.unit_id) : null,
                        small_unit_id: isBigUnit ? parseInt(formData.small_unit_id) : parseInt(formData.unit_id),
                        current_quantity: 0
                    })
                });
                const data = await res.json();
                if (!res.ok) {
                    showToast(data.detail || "Mahsulotni saqlashda xatolik", "error");
                    return;
                }
                productId = data.id;
            } else {
                productId = selectedProduct?.id;
            }

            const stockInRes = await fetch(`${API_URL}/stock-in`, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({
                    product_id: productId,
                    quantity: parseFloat(formData.quantity),
                    is_big_unit: isBigUnit,
                    price_per_unit: parseFloat(formData.price_per_unit),
                    conversion_rate: convRate,
                    expiration_date: formData.expiration_date || null
                })
            });
            const stockInData = await stockInRes.json();
            if (!stockInRes.ok) {
                showToast(stockInData.detail || "Kirimni saqlashda xatolik", "error");
                return;
            }

            showToast("Muvaffaqiyatli saqlandi!");
            fetchData();
            setView('inventory');
        } catch (err) {
            showToast("Xatolik", "error");
        }
    };

    const selectedUnitObj = units.find(u => u.id == formData.unit_id);
    const showConversion = selectedUnitObj ? !selectedUnitObj.is_small : false;

    return (
        <div className="view-container">
            <div className="header">
                <div className="title-group">
                    <h1>Kirim qilish (Stock In)</h1>
                    <p>Mahsulotlarni omborga qo'shish</p>
                </div>
            </div>

            <div className="card" style={{maxWidth: '800px', margin: '0 auto'}}>
                <div className="card-header">
                    <h2>Kirim formasi</h2>
                    <div className="inline-add">
                        <button className={`btn ${isNewProduct ? 'btn-primary' : 'btn-outline'}`} onClick={() => { setIsNewProduct(true); setSelectedProduct(null); }}>Yangi dori</button>
                        <button className={`btn ${!isNewProduct ? 'btn-primary' : 'btn-outline'}`} onClick={() => setIsNewProduct(false)}>Mavjud dori</button>
                    </div>
                </div>
                <form onSubmit={handleAddProduct}>
                    <div className="form-grid">
                        {!isNewProduct ? (
                            <div className="input-group" style={{gridColumn: 'span 2'}}>
                                <label>Dori qidirish</label>
                                <input type="text" list="products-list" placeholder="Qidirish..." value={searchQuery} onChange={(e) => {setSearchQuery(e.target.value); handleSelectExistingProduct(e.target.value);}} />
                                <datalist id="products-list">{products.map(p => <option key={p.id} value={p.name} />)}</datalist>
                                {selectedProduct && (
                                    <div style={{marginTop: '0.5rem', padding: '0.75rem', background: 'rgba(99, 102, 241, 0.05)', borderRadius: '8px', fontSize: '0.85rem'}}>
                                        <strong>{selectedProduct.name}</strong> — {selectedProduct.big_unit_name} / {selectedProduct.small_unit_name}
                                    </div>
                                )}
                            </div>
                        ) : (
                            <div className="input-group" style={{gridColumn: 'span 2'}}>
                                <label>Yangi dori nomi</label>
                                <input required type="text" value={formData.name} onChange={e => setFormData({...formData, name: e.target.value})} />
                            </div>
                        )}

                        <div className="input-group" style={{gridColumn: showConversion ? 'span 1' : 'span 2'}}>
                            <label>Hozirgi birligi</label>
                            <select required value={formData.unit_id} onChange={e => setFormData({...formData, unit_id: e.target.value})}>
                                <option value="">Tanlang</option>
                                {units.map(u => <option key={u.id} value={u.id}>{u.name}</option>)}
                            </select>
                        </div>

                        {showConversion && (
                            <>
                                <div className="input-group">
                                    <label>Kichik birligi</label>
                                    <select required value={formData.small_unit_id} onChange={e => setFormData({...formData, small_unit_id: e.target.value})}>
                                        <option value="">Tanlang</option>
                                        {units.filter(u => u.is_small).map(u => <option key={u.id} value={u.id}>{u.name}</option>)}
                                    </select>
                                </div>
                                <div className="input-group" style={{gridColumn: 'span 2'}}>
                                    <label>1 {selectedUnitObj?.name} = nechta {units.find(u=>u.id == formData.small_unit_id)?.name || 'kichik birlik'}?</label>
                                    <input required type="number" value={formData.conversion_rate} onChange={e => setFormData({...formData, conversion_rate: e.target.value})} placeholder="Masalan: 30" />
                                </div>
                            </>
                        )}

                        <div className="input-group">
                            <label>Miqdor</label>
                            <input required type="number" step="any" value={formData.quantity} onChange={e => setFormData({...formData, quantity: e.target.value})} />
                        </div>
                        <div className="input-group">
                            <label>Birlik narxi</label>
                            <input required type="number" step="any" value={formData.price_per_unit} onChange={e => setFormData({...formData, price_per_unit: e.target.value})} />
                        </div>
                        <div className="input-group">
                            <label>Yaroqlilik muddati</label>
                            <input type="date" value={formData.expiration_date} onChange={e => setFormData({...formData, expiration_date: e.target.value})} />
                        </div>
                    </div>
                    <button type="submit" className="btn btn-primary" style={{width: '100%', marginTop: '1rem'}}>Saqlash</button>
                </form>
            </div>
        </div>
    );
};

const StockOut = ({ products, departments, fetchData, setView, showToast }) => {
    const [stage, setStage] = useState(1);
    const [header, setHeader] = useState({ 
        department_id: '', 
        doc_number: '', 
        date: new Date().toISOString().split('T')[0],
        sort_strategy: 'fifo' // Default
    });
    const [items, setItems] = useState([]);
    const [currentItem, setCurrentItem] = useState({ product_id: '', requested_qty: '', given_qty: '', is_big_unit: false, conversion_rate: '', batch_id: '' });
    const [searchQuery, setSearchQuery] = useState('');
    const [selectedProduct, setSelectedProduct] = useState(null);
    const [availableBatches, setAvailableBatches] = useState([]);
    const [lastSavedId, setLastSavedId] = useState(null);

    const addItem = () => {
        if (!currentItem.product_id || !currentItem.given_qty || !currentItem.batch_id || !currentItem.conversion_rate) {
            showToast("Barcha maydonlarni, jumladan partiyani tanlang", "error");
            return;
        }
        const p = products.find(p => p.id == currentItem.product_id);
        const selectedBatch = availableBatches.find(b => b.id === currentItem.batch_id);
        
        if (!p || !selectedBatch) {
            showToast("Mahsulot yoki partiya topilmadi", "error");
            return;
        }

        const givenQty = parseFloat(currentItem.given_qty);
        const requestedQty = parseFloat(currentItem.requested_qty || currentItem.given_qty);
        const qtyInSmall = currentItem.is_big_unit ? givenQty * currentItem.conversion_rate : givenQty;

        if (givenQty <= 0 || requestedQty < 0 || Number.isNaN(qtyInSmall)) {
            showToast("Miqdor noto'g'ri kiritildi", "error");
            return;
        }

        if (selectedBatch.remaining_quantity < qtyInSmall) {
            showToast("Tanlangan partiyada yetarli qoldiq yo'q!", "error");
            return;
        }

        // Allow duplicates only if batch_id is different
        if (items.some(i => i.product_id == currentItem.product_id && i.is_big_unit == currentItem.is_big_unit && i.batch_id == currentItem.batch_id)) {
            showToast("Ushbu partiya allaqachon ro'yxatda bor", "error");
            return;
        }

        setItems([...items, { 
            ...currentItem, 
            requested_qty: requestedQty, 
            given_qty: givenQty, 
            name: p.name, 
            qtyInSmall, 
            price: selectedBatch.purchase_price_per_small,
            expiration: selectedBatch.expiration_date || 'Muddatsiz', 
            unitName: currentItem.is_big_unit ? p.big_unit_name : p.small_unit_name 
        }]);
        setCurrentItem({ product_id: '', requested_qty: '', given_qty: '', is_big_unit: false, conversion_rate: '', batch_id: '' });
        setSelectedProduct(null);
        setSearchQuery('');
        setAvailableBatches([]);
    };

    useEffect(() => {
        if (window.lucide) window.lucide.createIcons();
    }, [stage]);

    const handleSubmit = async () => {
        if (items.length === 0) {
            showToast("Kamida bitta mahsulot qo'shing", "error");
            return;
        }
        try {
            const res = await fetch(`${API_URL}/stock-out`, {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({
                    ...header,
                    department_id: parseInt(header.department_id),
                    items: items.map(i => ({ 
                        product_id: parseInt(i.product_id), 
                        requested_qty: parseFloat(i.requested_qty), 
                        given_qty: parseFloat(i.qtyInSmall), 
                        is_big_unit: i.is_big_unit,
                        batch_id: i.batch_id
                    }))
                })
            });
            const data = await res.json();
            if (res.ok) {
                showToast("Chiqim muvaffaqiyatli saqlandi!");
                setLastSavedId(data.header_id);
                setStage(4); // Success/Export stage
                fetchData();
            } else {
                showToast(data.detail, "error");
            }
        } catch (err) {
            showToast("Xatolik yuz berdi", "error");
        }
    };

    const exportTalabnoma = async () => {
        if (!lastSavedId) return;
        const res = await fetch(`${API_URL}/stock-out/${lastSavedId}`);
        const data = await res.json();
        if (!res.ok) {
            showToast(data.detail || "Talabnomani yuklashda xatolik", "error");
            return;
        }
        
        const exportData = data.items.map(it => {
            const is_big = !!it.is_big_unit;
            const conv = it.used_conversion_rate || 1;
            const unit_name = is_big ? it.big_unit_name : it.small_unit_name;
            const given_qty_display = is_big ? (it.given_qty / conv) : it.given_qty;
            const price_display = is_big ? (it.price_at_sale * conv) : it.price_at_sale;

            return {
                'Mahsulot': it.product_name,
                'Talab': it.requested_qty,
                'Berildi': given_qty_display,
                'Birlik': unit_name,
                'Narx': price_display,
                'Jami': it.total_price
            };
        });

        const ws = XLSX.utils.json_to_sheet(exportData);
        const wb = XLSX.utils.book_new();
        XLSX.utils.book_append_sheet(wb, ws, "Talabnoma");
        XLSX.writeFile(wb, `Talabnoma_${data.header.doc_number}.xlsx`);
    };

    return (
        <div className="view-container">
            <div className="header">
                <div className="title-group">
                    <h1>Chiqim qilish (Stock Out)</h1>
                    <p>Bosqichma-bosqich chiqim jarayoni</p>
                </div>
            </div>

            <div className="card" style={{maxWidth: '900px', margin: '0 auto'}}>
                <div className="card-header">
                    <div style={{display: 'flex', gap: '1rem'}}>
                        <span className={`badge ${stage >= 1 ? 'badge-ok' : ''}`}>1. Bo'lim va Strategiya</span>
                        <span className={`badge ${stage >= 2 ? 'badge-ok' : ''}`}>2. Talabnoma</span>
                        <span className={`badge ${stage >= 3 ? 'badge-ok' : ''}`}>3. Tasdiqlash</span>
                        {stage === 4 && <span className="badge badge-ok">4. Yakun</span>}
                    </div>
                </div>

                {stage === 1 && (
                    <div className="form-grid" style={{padding: '1.5rem'}}>
                        <div className="input-group">
                            <label>Bo'lim</label>
                            <select value={header.department_id} onChange={e => setHeader({...header, department_id: e.target.value})}>
                                <option value="">Tanlang</option>
                                {departments.map(d => <option key={d.id} value={d.id}>{d.name}</option>)}
                            </select>
                        </div>
                        <div className="input-group">
                            <label>Hujjat raqami</label>
                            <input type="text" value={header.doc_number} onChange={e => setHeader({...header, doc_number: e.target.value})} />
                        </div>
                        <div className="input-group">
                            <label>Sana</label>
                            <input type="date" value={header.date} onChange={e => setHeader({...header, date: e.target.value})} />
                        </div>
                        <div className="input-group" style={{gridColumn: 'span 3'}}>
                            <label>Chiqim qilish navbati (Strategiya)</label>
                            <div style={{display: 'flex', gap: '2rem', marginTop: '0.5rem', background: '#f8fafc', padding: '1rem', borderRadius: '8px', border: '1px solid var(--border)'}}>
                                <label style={{display: 'flex', alignItems: 'center', gap: '0.5rem', cursor: 'pointer', opacity: 0.5}}>
                                    <input type="radio" name="strategy" value="fifo" disabled checked={false} />
                                    <strong>FIFO</strong> (Avto)
                                </label>
                                <label style={{display: 'flex', alignItems: 'center', gap: '0.5rem', cursor: 'pointer', opacity: 0.5}}>
                                    <input type="radio" name="strategy" value="expiration" disabled checked={false} />
                                    <strong>FEFO</strong> (Avto)
                                </label>
                                <label style={{display: 'flex', alignItems: 'center', gap: '0.5rem', cursor: 'pointer', color: 'var(--primary)'}}>
                                    <input type="radio" name="strategy" value="manual" checked={true} readOnly />
                                    <strong>QO'LDA TANLASH</strong> (Partiyalar orasidan koeffitsient bo'yicha)
                                </label>
                            </div>
                        </div>

                        <button className="btn btn-primary" style={{gridColumn: 'span 3', marginTop: '1rem'}} onClick={() => {
                            if (!header.department_id || !header.doc_number) {
                                showToast("Bo'lim va hujjat raqamini kiriting", "error");
                                return;
                            }
                            setStage(2);
                        }}>Davom etish</button>
                    </div>
                )}

                {stage === 2 && (
                    <div style={{padding: '1.5rem'}}>
                        <div className="form-grid" style={{background: '#f8fafc', padding: '1rem', borderRadius: '8px', marginBottom: '1rem'}}>
                            <div className="input-group" style={{gridColumn: 'span 2'}}>
                                <label>Dori nomi (Live Search)</label>
                                <input 
                                    type="text" 
                                    list="out-products"
                                    placeholder="Qidirish..." 
                                    value={searchQuery}
                                    onChange={(e) => {
                                        setSearchQuery(e.target.value);
                                        const p = products.find(p => p.name === e.target.value);
                                        if (p) {
                                            setSelectedProduct(p);
                                            setCurrentItem({ product_id: p.id, is_big_unit: false, conversion_rate: '', batch_id: '', requested_qty: '', given_qty: '' });
                                            fetch(`${API_URL}/products/${p.id}/batches`)
                                                .then(res => res.json())
                                                .then(data => setAvailableBatches(data.map(b => ({...b, big_rem: b.remaining_quantity / (b.conversion_rate || 1)}))));
                                        } else {
                                            setSelectedProduct(null);
                                            setAvailableBatches([]);
                                        }
                                    }}
                                />
                                <datalist id="out-products">
                                    {products.map(p => <option key={p.id} value={p.name} />)}
                                </datalist>
                            </div>
                            
                            {(() => {
                                const allowedBatchesByUnit = availableBatches.filter(b => {
                                    if (currentItem.is_big_unit) return b.is_big_unit; // Must be big unit to be checked out as big unit
                                    return true; // Small unit can be checked out from anywhere
                                }).sort((a,b) => (a.expiration_date || '9999').localeCompare(b.expiration_date || '9999'));

                                const availableRates = [...new Set(allowedBatchesByUnit.map(b => b.conversion_rate || 1))];
                                const batchesToSelect = allowedBatchesByUnit.filter(b => (b.conversion_rate || 1) === currentItem.conversion_rate);

                                const maxAvail = currentItem.batch_id 
                                    ? (() => { 
                                        const b = batchesToSelect.find(x => x.id === currentItem.batch_id); 
                                        return b ? (currentItem.is_big_unit ? Math.floor(b.big_rem) : b.remaining_quantity) : 0; 
                                      })()
                                    : 0;

                                return (
                                    <>
                                        <div className="input-group">
                                            <label>Qaysi birlikda chiqadi?</label>
                                             <select 
                                                value={currentItem.is_big_unit} 
                                                onChange={e => setCurrentItem({...currentItem, is_big_unit: e.target.value === 'true', conversion_rate: '', batch_id: '', requested_qty: '', given_qty: ''})}
                                            >
                                                <option value="false">{selectedProduct?.small_unit_name || 'Dona'}</option>
                                                <option 
                                                    value="true" 
                                                    disabled={!selectedProduct || !selectedProduct.big_unit_id || !availableBatches.some(b => b.is_big_unit)}
                                                >
                                                    {selectedProduct?.big_unit_name || 'Upakovka'}
                                                </option>
                                            </select>
                                        </div>

                                        <div className="input-group">
                                            <label>Qadoq (Koeffitsientni tanlang)</label>
                                            <select 
                                                required
                                                value={currentItem.conversion_rate}
                                                onChange={e => setCurrentItem({...currentItem, conversion_rate: parseFloat(e.target.value), batch_id: '', requested_qty: '', given_qty: ''})}
                                            >
                                                <option value="" disabled>Tanlang</option>
                                                {availableRates.map(rate => (
                                                    <option key={rate} value={rate}>
                                                        {rate > 1 ? `1 ${selectedProduct?.big_unit_name} = ${rate} ${selectedProduct?.small_unit_name}` : `Dona (Koef: 1)`}
                                                    </option>
                                                ))}
                                            </select>
                                        </div>

                                        <div className="input-group" style={{gridColumn: 'span 2'}}>
                                            <label>Mavjud partiyalar (Yaroqlilik muddati)</label>
                                            <select 
                                                required
                                                value={currentItem.batch_id}
                                                onChange={e => setCurrentItem({...currentItem, batch_id: parseInt(e.target.value), requested_qty: '', given_qty: ''})}
                                            >
                                                <option value="" disabled>Tanlang</option>
                                                {batchesToSelect.map(b => {
                                                    const rem = currentItem.is_big_unit ? b.big_rem : b.remaining_quantity;
                                                    const remDisplay = Number.isInteger(rem) ? rem : rem.toFixed(2);
                                                    return (
                                                        <option key={b.id} value={b.id}>
                                                            Yaroqlilik: {b.expiration_date || 'Muddatsiz'} — (Qoldiq: {remDisplay})
                                                        </option>
                                                    );
                                                })}
                                            </select>
                                        </div>

                                        <div className="input-group">
                                            <label>
                                                Talab
                                                {currentItem.batch_id && (
                                                    <span className="badge badge-low" style={{marginLeft: '0.5rem', fontSize: '0.65rem'}}>Maks: {maxAvail}</span>
                                                )}
                                            </label>
                                            <input type="number" value={currentItem.requested_qty} onChange={e => setCurrentItem({...currentItem, requested_qty: e.target.value})} disabled={!currentItem.batch_id} />
                                        </div>
                                        <div className="input-group">
                                            <label>Berildi</label>
                                            <input type="number" value={currentItem.given_qty} onChange={e => setCurrentItem({...currentItem, given_qty: e.target.value})} disabled={!currentItem.batch_id} />
                                        </div>
                                        <button className="btn btn-outline" style={{marginTop: 'auto', gridColumn: 'span 2'}} onClick={addItem}>Qo'shish</button>
                                    </>
                                );
                            })()}
                        </div>

                        <div className="table-container">
                            <table>
                                <thead>
                                    <tr>
                                        <th>Mahsulot</th>
                                        <th>Birlik</th>
                                        <th>Qadoq</th>
                                        <th>Yaroqlilik</th>
                                        <th>Talab</th>
                                        <th>Berildi</th>
                                        <th>Jami (kichik)</th>
                                        <th>Amal</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    {items.map((item, idx) => (
                                        <tr key={idx}>
                                            <td>{item.name}</td>
                                            <td>{item.unitName}</td>
                                            <td>
                                                {item.conversion_rate > 1 ? `1:${item.conversion_rate}` : '1:1'}
                                            </td>
                                            <td style={{color: 'var(--red)', fontSize: '0.85rem'}}>{item.expiration}</td>
                                            <td>{item.requested_qty}</td>
                                            <td>{item.given_qty}</td>
                                            <td>{item.qtyInSmall}</td>
                                            <td><button onClick={() => setItems(items.filter((_, i) => i !== idx))} style={{color: 'var(--red)', border: 'none', background: 'none', cursor: 'pointer'}}>O'chirish</button></td>
                                        </tr>
                                    ))}
                                </tbody>
                            </table>
                        </div>
                        <div style={{display: 'flex', gap: '1rem', marginTop: '1.5rem'}}>
                            <button className="btn btn-outline" onClick={() => setStage(1)}>Orqaga</button>
                            <button className="btn btn-primary" style={{flex: 1}} onClick={() => {
                                if (items.length === 0) {
                                    showToast("Kamida bitta mahsulot qo'shing", "error");
                                    return;
                                }
                                setStage(3);
                            }}>Tasdiqlash bosqichiga o'tish</button>
                        </div>
                    </div>
                )}

                {stage === 3 && (
                    <div style={{padding: '1.5rem'}}>
                        <h3>Tasdiqlash</h3>
                        <p>Bo'lim: {departments.find(d => d.id == header.department_id)?.name}</p>
                        <p>Hujjat: {header.doc_number}</p>
                        <p>Sana: {header.date}</p>
                        <div className="table-container" style={{margin: '1rem 0'}}>
                            <table>
                                <thead>
                                    <tr><th>№</th><th>Dori nomi</th><th>Miqdor</th><th>Summa (son)</th><th>Summa (yozuvda)</th></tr>
                                </thead>
                                <tbody>
                                    {items.map((i, idx) => {
                                        const subTotal = i.qtyInSmall * (i.price || 0);
                                        return (
                                            <tr key={idx}>
                                                <td>{idx+1}</td>
                                                <td>{i.name}</td>
                                                <td>{i.given_qty} {i.unitName}</td>
                                                <td>{subTotal.toLocaleString()} so'm</td>
                                                <td style={{fontSize: '0.8rem', fontStyle: 'italic', color: 'var(--text-secondary)'}}>{numberToWordsUz(Math.round(subTotal))}</td>
                                            </tr>
                                        );
                                    })}
                                </tbody>
                                <tfoot>
                                    {(() => {
                                        const total = items.reduce((acc, curr) => acc + (curr.qtyInSmall * (curr.price || 0)), 0);
                                        return (
                                            <>
                                                <tr>
                                                    <td colSpan="3" style={{textAlign: 'right', fontWeight: 'bold'}}>JAMI:</td>
                                                    <td style={{fontWeight: 'bold', color: 'var(--primary)'}}>
                                                        {total.toLocaleString()} ({numberToWordsUz(Math.round(total))})
                                                    </td>
                                                </tr>
                                            </>
                                        );
                                    })()}
                                </tfoot>
                            </table>
                        </div>
                        <div style={{display: 'flex', gap: '1rem'}}>
                            <button className="btn btn-outline" onClick={() => setStage(2)}>Tahrirlash</button>
                            <button className="btn btn-primary" style={{flex: 1}} onClick={handleSubmit}>OMBORDAN CHIQARISH</button>
                        </div>
                    </div>
                )}

                {stage === 4 && (
                    <div style={{padding: '3rem', textAlign: 'center'}}>
                        <i data-lucide="check-circle" style={{width: '64px', height: '64px', color: 'var(--primary)', marginBottom: '1rem'}}></i>
                        <h2>Muvaffaqiyatli saqlandi!</h2>
                        <p style={{marginBottom: '2rem'}}>Talabnoma tizimga kiritildi va ombor qoldig'i yangilandi.</p>
                        <div style={{display: 'flex', gap: '1rem', justifyContent: 'center'}}>
                            <button className="btn btn-primary" onClick={() => {
                                const h = talabnomalar.find(x => x.id == lastSavedId) || header;
                                try {
                                    const a = document.createElement('a');
                                    a.href = `${API_URL}/stock-out/${lastSavedId}/docx`;
                                    a.download = `Talabnoma_${h.doc_number}.docx`;
                                    document.body.appendChild(a); a.click(); a.remove();
                                } catch (e) { showToast("Xatolik", "error"); }
                            }}>
                                <i data-lucide="download"></i> Talabnomani Wordda yuklash
                            </button>
                            <button className="btn btn-outline" onClick={() => setView('dashboard')}>
                                Bosh sahifaga qaytish
                            </button>
                        </div>
                    </div>
                )}
            </div>
        </div>
    );
};

const Reports = ({ showToast, setView, setSelectedDepartmentId, setSelectedStockOutId, fetchData }) => {
    const [talabnomalar, setTalabnomalar] = useState([]);
    const [loadingReports, setLoadingReports] = useState(false);

    const fetchTalabnomalar = async () => {
        setLoadingReports(true);
        try {
            const res = await fetch(`${API_URL}/stock-out`);
            const data = await res.json();
            setTalabnomalar(Array.isArray(data) ? data : []);
        } catch (err) {}
        setLoadingReports(false);
    };

    useEffect(() => {
        fetchTalabnomalar();
    }, []);

    const handleDeleteTalabnoma = async (id) => {
        if (!confirm("Haqiqatan ham ushbu talabnomani o'chirib, dorilarni omborga qaytarmoqchimisiz?")) return;
        try {
            const res = await fetch(`${API_URL}/stock-out/${id}`, { method: 'DELETE' });
            if (res.ok) {
                showToast("Talabnoma o'chirildi va qoldiqlar qaytarildi");
                fetchTalabnomalar();
                fetchData(); // Global refresh
            } else {
                showToast("O'chirishda xatolik", "error");
            }
        } catch (err) { showToast("Tarmoq xatosi", "error"); }
    };

    const exportBalance = async () => {
        const res = await fetch(`${API_URL}/reports/balance`);
        const data = await res.json();
        const ws = XLSX.utils.json_to_sheet(data);
        const wb = XLSX.utils.book_new();
        XLSX.utils.book_append_sheet(wb, ws, "Qoldiq");
        XLSX.writeFile(wb, `Ombor_Qoldigi_${new Date().toLocaleDateString()}.xlsx`);
    };

    const exportSingleTalabnoma = async (headerId, docNum) => {
        try {
            const res = await fetch(`${API_URL}/stock-out/${headerId}/docx`);
            if (!res.ok) throw new Error("Yuklab olishda xatolik");
            const blob = await res.blob();
            const url = window.URL.createObjectURL(blob);
            const a = document.createElement('a'); a.href = url; a.download = `Talabnoma_${docNum}.docx`;
            document.body.appendChild(a); a.click(); a.remove();
        } catch (err) { showToast("Word faylni yuklashda xatolik", "error"); }
    };

    return (
        <div className="view-container">
            <div className="header"><h1>Hisobotlar va Export</h1></div>
            <div className="card" style={{marginBottom: '2rem'}}>
                <div className="card-header"><h2>Umumiy hisobotlar</h2></div>
                <div style={{padding: '1.5rem'}}>
                    <button className="btn btn-primary" onClick={exportBalance}><i data-lucide="download"></i> Ombor qoldig'ini Excelga yuklash</button>
                </div>
            </div>
            <div className="card">
                <div className="card-header"><h2>Barcha talabnomalar (Chiqimlar)</h2></div>
                <div className="table-container">
                    <table>
                        <thead>
                            <tr><th>Sana</th><th>Hujjat №</th><th>Bo'lim</th><th>Summa</th><th>Amallar</th></tr>
                        </thead>
                        <tbody>
                            {talabnomalar.map(t => (
                                <tr key={t.id}>
                                    <td>{t.date}</td>
                                    <td onClick={()=>{setSelectedStockOutId(t.id); setView('stock_out_detail');}} style={{color:'var(--primary)', fontWeight:600, cursor:'pointer'}}>
                                        #{t.doc_number}
                                    </td>
                                    <td onClick={()=>{setSelectedDepartmentId(t.department_id); setView('department_detail');}} style={{color:'var(--primary)', fontWeight:600, cursor:'pointer'}}>
                                        {t.department_name}
                                    </td>
                                    <td>{t.total_amount?.toLocaleString()} so'm</td>
                                    <td>
                                        <div style={{display:'flex', gap:'0.5rem'}}>
                                            <button type="button" className="btn btn-outline" style={{padding:'0.4rem'}} onClick={() => exportSingleTalabnoma(t.id, t.doc_number)}>Word</button>
                                            <button type="button" className="btn btn-outline" style={{padding:'0.4rem', color:'var(--red)'}} onClick={() => handleDeleteTalabnoma(t.id)}>O'chirish</button>
                                        </div>
                                    </td>
                                </tr>
                            ))}
                        </tbody>
                    </table>
                </div>
            </div>
        </div>
    );
};

const Units = ({ units, fetchData, showToast }) => {
    const [name, setName] = useState('');
    const [isSmall, setIsSmall] = useState(false);

    const handleAdd = async (e) => {
        e.preventDefault();
        const res = await fetch(`${API_URL}/units`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ name, is_small: isSmall })
        });
        if (res.ok) {
            showToast("Birlik qo'shildi!");
            setName('');
            fetchData();
        } else {
            showToast("Xatolik bo'ldi", "error");
        }
    };

    const handleDelete = async (unitId) => {
        if (!unitId) { showToast("ID topilmadi", "error"); return; }
        if (!confirm("Ushbu birlikni o'chirmoqchimisiz?")) return;
        
        try {
            const res = await fetch(`${API_URL}/units/${unitId}`, {
                method: 'DELETE'
            });
            const data = await res.json();
            if (res.ok) {
                showToast("Birlik muvaffaqiyatli o'chirildi");
                fetchData();
            } else {
                showToast(data.detail || "O'chirishda xatolik", "error");
            }
        } catch (err) {
            showToast("Server bilan bog'lanishda xatolik", "error");
        }
    };

    return (
        <div className="view-container">
            <div className="header">
                <h1>O'lchov birliklari</h1>
            </div>
            <div className="card" style={{maxWidth: '500px', marginBottom: '2rem'}}>
                <form onSubmit={handleAdd} className="form-grid" style={{padding: '1rem'}}>
                    <div className="input-group" style={{gridColumn: 'span 2'}}>
                        <label>Birlik nomi</label>
                        <input required type="text" value={name} onChange={e => setName(e.target.value)} placeholder="Masalan: Upakovka" />
                    </div>
                    <div className="input-group" style={{gridColumn: 'span 2'}}>
                        <label style={{display: 'flex', alignItems: 'center', gap: '0.5rem'}}>
                            <input type="checkbox" checked={isSmall} onChange={e => setIsSmall(e.target.checked)} />
                            Eng kichik birlikmi? (Dona, Ml va h.k.)
                        </label>
                    </div>
                    <button className="btn btn-primary" style={{gridColumn: 'span 2'}}>Qo'shish</button>
                </form>
            </div>
            <div className="card">
                <div className="table-container">
                    <table>
                        <thead>
                            <tr><th>Nomi</th><th>Turi</th><th>Amal</th></tr>
                        </thead>
                        <tbody>
                            {units.map(u => (
                                <tr key={u.id}>
                                    <td>{u.name}</td>
                                    <td>{u.is_small ? <span className="badge badge-low">Kichik</span> : <span className="badge badge-ok">Katta</span>}</td>
                                    <td><button type="button" onClick={() => handleDelete(u.id)} style={{color: 'var(--red)', border: 'none', background: 'none'}}>O'chirish</button></td>
                                </tr>
                            ))}
                        </tbody>
                    </table>
                </div>
            </div>
        </div>
    );
};

const ProductDetail = ({ productId, products, setView, backView, setSelectedDepartmentId, setSelectedStockOutId, showToast, fetchData }) => {
    const [history, setHistory] = useState([]);
    const [batches, setBatches] = useState([]);
    const [loading, setLoading] = useState(false);
    const [tab, setTab] = useState('history'); // 'history' or 'batches'
    const [sortAsc, setSortAsc] = useState(false);
    const [sortField, setSortField] = useState('created_at');
    const [selectedConv, setSelectedConv] = useState(null);
    
    // Use loose equality (==) to handle string/number comparison
    const product = products.find(p => p.id == productId);


    const sortedBatches = useMemo(() => {
        const list = [...batches];
        list.sort((a, b) => {
            if (sortField === 'expiration_date') {
                const aVal = a.expiration_date || '9999-12-31';
                const bVal = b.expiration_date || '9999-12-31';
                if (aVal === bVal) {
                    return (a.created_at || '').localeCompare(b.created_at || '');
                }
                return sortAsc ? aVal.localeCompare(bVal) : bVal.localeCompare(aVal);
            } else {
                const aVal = a.created_at || '';
                const bVal = b.created_at || '';
                return sortAsc ? aVal.localeCompare(bVal) : bVal.localeCompare(aVal);
            }
        });
        return list;
    }, [batches, sortField, sortAsc]);

    const uniqueConvs = useMemo(() => {
        const set = new Set();
        batches.forEach(b => set.add(b.conversion_rate || 1));
        history.forEach(h => set.add(h.type === 'KIRIM' ? (h.conversion_rate || 1) : (product?.last_conversion_rate || 1)));
        if (set.size === 0 && product) set.add(product.last_conversion_rate || 1);
        return Array.from(set).sort((a, b) => a - b);
    }, [batches, history, product]);

    useEffect(() => {
        if (!selectedConv && uniqueConvs.length > 0) {
            setSelectedConv(uniqueConvs[0]);
        } else if (selectedConv && !uniqueConvs.includes(selectedConv) && uniqueConvs.length > 0) {
            setSelectedConv(uniqueConvs[0]);
        }
    }, [uniqueConvs, selectedConv]);

    const filteredHistory = useMemo(() => {
        return history.filter(h => {
            const conv = h.type === 'KIRIM' ? (h.conversion_rate || 1) : (product?.last_conversion_rate || 1);
            return conv === selectedConv;
        });
    }, [history, product, selectedConv]);

    const filteredBatches = useMemo(() => {
        return sortedBatches.filter(b => (b.conversion_rate || 1) === selectedConv);
    }, [sortedBatches, selectedConv]);

    const handleBatchSort = (field) => {
        if (sortField === field) {
            setSortAsc(prev => !prev);
            return;
        }
        setSortField(field);
        setSortAsc(field === 'expiration_date');
    };


    useEffect(() => {
        if (productId) {
            fetchHistory();
            fetchBatches();
        }
    }, [productId]);

    const fetchHistory = async () => {
        setLoading(true);
        try {
            const res = await fetch(`${API_URL}/products/${productId}/history`);
            const data = await res.json();
            setHistory(Array.isArray(data) ? data : []);
        } catch (err) { setHistory([]); }
        setLoading(false);
    };

    const fetchBatches = async () => {
        try {
            const res = await fetch(`${API_URL}/products/${productId}/batches`);
            const data = await res.json();
            setBatches(Array.isArray(data) ? data : []);
        } catch (err) { setBatches([]); }
    };

    const handleDeleteBatch = async (batchId) => {
        if (!confirm("Haqiqatan ham ushbu kirimni o'chirmoqchimisiz?")) return;
        try {
            const res = await fetch(`${API_URL}/batches/${batchId}`, { method: 'DELETE' });
            if (res.ok) {
                showToast("Kirim muvaffaqiyatli o'chirildi", "success");
                fetchHistory();
                fetchBatches();
                if (fetchData) fetchData();
            } else {
                const data = await res.json();
                showToast(data.detail || "O'chirishda xatolik", "error");
            }
        } catch (err) {
            showToast("Tarmoq xatosi", "error");
        }
    };

    useEffect(() => {
        if (typeof lucide !== 'undefined') lucide.createIcons();
    }, [tab, sortedBatches, history, sortField, sortAsc]);

    if (!product) return <div>Mahsulot topilmadi</div>;

    return (
        <div className="view-container">
            <div className="header">
                <div className="title-group">
                    <div style={{display: 'flex', alignItems: 'center', gap: '1rem'}}>
                        <button className="btn btn-outline" style={{padding: '0.4rem'}} onClick={() => setView(backView || 'inventory')}>
                            <i data-lucide="arrow-left"></i>
                        </button>
                        <h1>{product.name}</h1>
                    </div>
                    <p>Mahsulot haqida batafsil ma'lumot va harakatlar tarixi</p>
                </div>
            </div>

            <div className="stats-grid">
                <div className="stat-card">
                    <span className="label">Jami qoldiq</span>
                    <span className="value">{product.current_quantity} {product.small_unit_name}</span>
                </div>
                <div className="stat-card">
                    <span className="label">Birlik turi</span>
                    <span className="value">{product.big_unit_name} / {product.small_unit_name}</span>
                </div>
                <div className="stat-card">
                    <span className="label">Oxirgi kirim koef.</span>
                    <span className="value">1:{product.last_conversion_rate}</span>
                </div>
            </div>

            <div className="card" style={{marginTop: '2rem', padding: '1rem', background: 'var(--surface)'}}>
                <h3 style={{fontSize: '1rem', marginBottom: '0.8rem', color: 'var(--text-light)'}}>Koeffitsient bo'yicha kategoriya tanlang:</h3>
                <div style={{display: 'flex', gap: '0.5rem', overflowX: 'auto', paddingBottom: '0.5rem'}}>
                    {uniqueConvs.map(conv => (
                        <button 
                            key={conv}
                            className={`btn ${selectedConv === conv ? 'btn-primary' : 'btn-outline'}`}
                            onClick={() => setSelectedConv(conv)}
                            style={{whiteSpace: 'nowrap', minWidth: '120px'}}
                        >
                            {conv > 1 ? `1 ${product.big_unit_name} = ${conv} ${product.small_unit_name}` : `Faqat ${product.small_unit_name}`}
                        </button>
                    ))}
                </div>
            </div>

            {/* Tab switcher */}
            <div className="card" style={{marginTop: '2rem'}}>
                <div className="card-header">
                    <div className="inline-add">
                        <button className={`btn ${tab === 'history' ? 'btn-primary' : 'btn-outline'}`} onClick={() => setTab('history')}>Harakatlar tarixi</button>
                        <button className={`btn ${tab === 'batches' ? 'btn-primary' : 'btn-outline'}`} onClick={() => setTab('batches')}>Mavjud partiyalar</button>
                    </div>
                    <button className="btn btn-outline" onClick={() => { fetchHistory(); fetchBatches(); }}><i data-lucide="refresh-cw"></i> Yangilash</button>
                </div>

                {tab === 'history' && (
                    <div className="table-container">
                        <table>
                            <thead>
                                <tr>
                                    <th>Sana</th>
                                    <th>Tur</th>
                                    <th>Koef</th>
                                    <th>Tavsif</th>
                                    <th>Miqdor</th>
                                    <th>Narx</th>
                                    <th>Amal</th>
                                </tr>
                            </thead>
                            <tbody>
                                {Array.isArray(filteredHistory) && filteredHistory.map((h, idx) => (
                                    <tr key={idx}>
                                        <td>{new Date(h.created_at).toLocaleString()}</td>
                                        <td>
                                            <span className={`badge ${h.type === 'KIRIM' ? 'badge-ok' : 'badge-low'}`}>
                                                {h.type}
                                            </span>
                                        </td>
                                        <td>
                                            {(() => {
                                                const conv = h.type === 'KIRIM' ? (h.conversion_rate || 1) : (product.last_conversion_rate || 1);
                                                return conv > 1 ? (
                                                    <span className="badge badge-ok" style={{fontSize:'0.7rem'}}>1:{conv}</span>
                                                ) : (
                                                    <span style={{opacity:0.5}}>—</span>
                                                );
                                            })()}
                                        </td>
                                        <td>
                                            {h.type === 'CHIQIM' ? (
                                                <span>
                                                    <span 
                                                        onClick={()=>{setSelectedDepartmentId(h.department_id); setView('department_detail');}} 
                                                        style={{color:'var(--primary)', cursor:'pointer', fontWeight:600}}
                                                    >
                                                        {h.department_name}
                                                    </span>
                                                    {" ("}
                                                    <span 
                                                        onClick={()=>{setSelectedStockOutId(h.header_id); setView('stock_out_detail');}} 
                                                        style={{color:'var(--primary)', cursor:'pointer', fontWeight:600}}
                                                    >
                                                        #{h.doc_number}
                                                    </span>
                                                    {")"}
                                                </span>
                                            ) : (
                                                h.description
                                            )}
                                        </td>
                                        <td style={{fontWeight: 600, color: h.type === 'KIRIM' ? 'var(--primary)' : 'var(--red)'}}>
                                            {(() => {
                                                if (h.type === 'CHIQIM') {
                                                    const req = h.requested_qty || 0;
                                                    if (h.is_big_unit) {
                                                        return `-${req % 1 === 0 ? req : req.toFixed(2)} ${product.big_unit_name}`;
                                                    } else {
                                                        return `-${req % 1 === 0 ? req : req.toFixed(2)} ${product.small_unit_name}`;
                                                    }
                                                } else { // KIRIM
                                                    const req = h.entered_quantity || h.quantity;
                                                    if (h.is_big_unit) {
                                                        return `+${req % 1 === 0 ? req : req.toFixed(2)} ${product.big_unit_name}`;
                                                    } else {
                                                        return `+${req % 1 === 0 ? req : req.toFixed(2)} ${product.small_unit_name}`;
                                                    }
                                                }
                                            })()}
                                        </td>
                                        <td>
                                            {(() => {
                                                if (h.type === 'CHIQIM') {
                                                    const req = h.requested_qty || 1;
                                                    const exactPrice = (h.total_price || 0) / req;
                                                    return exactPrice?.toLocaleString();
                                                } else { // KIRIM
                                                    const price = h.entered_price || (h.is_big_unit ? h.price * (h.conversion_rate || 1) : h.price);
                                                    return price?.toLocaleString();
                                                }
                                            })()} so'm
                                        </td>
                                        <td>
                                            {h.type === 'KIRIM' && (
                                                <button 
                                                    className="btn btn-outline" 
                                                    style={{padding: '0.2rem 0.5rem', color: 'var(--red)', borderColor: 'var(--red)'}}
                                                    onClick={() => handleDeleteBatch(h.id)}
                                                    title="O'chirish"
                                                >
                                                    O'chirish
                                                </button>
                                            )}
                                        </td>
                                    </tr>
                                ))}
                                {filteredHistory.length === 0 && !loading && (
                                    <tr><td colSpan="7" style={{textAlign: 'center', padding: '2rem'}}>Harakatlar topilmadi</td></tr>
                                )}
                            </tbody>
                        </table>
                    </div>
                )}

                {tab === 'batches' && (
                    <div className="table-container">
                        <table>
                            <thead>
                                <tr>
                                    <th>Kirim sanasi</th>
                                    <th>Koeffitsient</th>
                                    <th>Kiritilgan</th>
                                    <th>Qoldiq</th>
                                    <th>Narx</th>
                                    <th>Yaroqlilik</th>
                                </tr>
                            </thead>
                            <tbody>
                                {filteredBatches.map((b) => {
                                            const conv = b.conversion_rate || 1;
                                            const entryQty = b.entered_quantity || b.quantity;
                                            const entryPrice = b.entered_price || b.purchase_price_per_small;
                                            
                                            const remInSmall = b.remaining_quantity;
                                            const remInEntry = b.is_big_unit ? remInSmall / conv : remInSmall;

                                            return (
                                                <tr key={b.id}>
                                                    <td>{new Date(b.created_at).toLocaleDateString()}</td>
                                                    <td>
                                                        {conv > 1 ? (
                                                            <span className="badge badge-ok">1:{conv}</span>
                                                        ) : (
                                                            <span style={{opacity:0.5}}>—</span>
                                                        )}
                                                    </td>
                                                    <td>
                                                        {entryQty % 1 === 0 ? entryQty : entryQty.toFixed(2)} {b.is_big_unit ? product.big_unit_name : product.small_unit_name}
                                                    </td>
                                                    <td style={{fontWeight: 600, color: remInSmall > 0 ? 'var(--primary)' : 'var(--red)'}}>
                                                        {remInEntry % 1 === 0 ? remInEntry : remInEntry.toFixed(2)} {b.is_big_unit ? product.big_unit_name : product.small_unit_name}
                                                    </td>
                                                    <td>{entryPrice?.toLocaleString()} so'm</td>
                                                    <td style={{fontWeight: 600, color: 'var(--red)'}}>{b.expiration_date || '—'}</td>
                                                </tr>
                                            );
                                        })}
                                {batches.length === 0 && (
                                    <tr><td colSpan="6" style={{textAlign: 'center', padding: '2rem'}}>Mavjud partiyalar yo'q</td></tr>
                                )}
                            </tbody>
                        </table>
                    </div>
                )}
            </div>
        </div>
    );
};

// --- Main App Component ---

const App = () => {
    const [view, setView] = useState('dashboard');
    const [originView, setOriginView] = useState(null);
    const [selectedProductId, setSelectedProductId] = useState(null);
    const [selectedDepartmentId, setSelectedDepartmentId] = useState(null);
    const [selectedStockOutId, setSelectedStockOutId] = useState(null);
    const [products, setProducts] = useState([]);
    const [units, setUnits] = useState([]);
    const [departments, setDepartments] = useState([]);
    const [stats, setStats] = useState(null);
    const [expMonths, setExpMonths] = useState(1);
    const [loading, setLoading] = useState(false);
    const [toast, setToast] = useState(null);

    // Initial load
    useEffect(() => {
        fetchData();
        const interval = setInterval(fetchStats, 30000); // Auto refresh stats every 30s
        return () => clearInterval(interval);
    }, [expMonths]);

    const fetchData = async () => {
        setLoading(true);
        try {
            const [pRes, uRes, dRes] = await Promise.all([
                fetch(`${API_URL}/products`),
                fetch(`${API_URL}/units`),
                fetch(`${API_URL}/departments`)
            ]);
            setProducts(await pRes.json());
            setUnits(await uRes.json());
            setDepartments(await dRes.json());
            await fetchStats();
        } catch (err) {
            console.error("Fetch error:", err);
            showToast("Ma'lumotlarni yuklashda xatolik yuz berdi", "error");
        }
        setLoading(false);
    };

    const fetchStats = async () => {
        try {
            const res = await fetch(`${API_URL}/dashboard/stats?months=${expMonths}`);
            setStats(await res.json());
        } catch (err) {}
    };

    const showToast = (message, type = "success") => {
        setToast({ message, type });
        setTimeout(() => setToast(null), 3000);
    };

    const deleteProduct = async (id) => {
        if (!id) return;
        if (!window.confirm("Haqiqatan ham ushbu dorini va unga bog'liq barcha ma'lumotlarni o'chirib tashlamoqchimisiz?")) return;
        
        console.log("Deleting product ID:", id);
        setLoading(true);
        try {
            const res = await fetch(`${API_URL}/products/${id}`, {
                method: 'DELETE'
            });
            if (res.ok) {
                showToast("Dori muvaffaqiyatli o'chirildi");
                fetchData();
            } else {
                const data = await res.json();
                showToast(data.detail || "O'chirishda xatolik", "error");
            }
        } catch (err) {
            showToast("Server bilan bog'lanishda xatolik", "error");
        }
        setLoading(false);
    };

    return (
        <div className="app-container">
            <Sidebar view={view} setView={setView} />
            <div className="main-content">
                {view === 'dashboard' && <Dashboard stats={stats} fetchData={fetchStats} expMonths={expMonths} setExpMonths={setExpMonths} setView={setView} setSelectedProductId={(id)=>{setSelectedProductId(id); setOriginView('dashboard'); setView('product_detail'); }} />}
                {view === 'inventory' && <Inventory products={products} setView={setView} setSelectedProductId={(id)=>{setSelectedProductId(id); setOriginView('inventory'); setView('product_detail'); }} deleteProduct={deleteProduct} />}
                {view === 'departments' && <Departments departments={departments} setView={setView} setSelectedDepartmentId={(id)=>{setSelectedDepartmentId(id); setOriginView('departments'); setView('department_detail'); }} fetchData={fetchData} showToast={showToast} />}
                {view === 'stock_in' && <StockIn products={products} units={units} fetchData={fetchData} setView={setView} showToast={showToast} />}
                {view === 'stock_out' && <StockOut products={products} departments={departments} fetchData={fetchData} setView={setView} showToast={showToast} />}
                {view === 'units' && <Units units={units} fetchData={fetchData} showToast={showToast} />}
                {view === 'stock_out_detail' && (
                    <StockOutDetail 
                        stockOutId={selectedStockOutId} 
                        setView={(v) => setView(v)} 
                        backView={originView || 'reports'}
                        showToast={showToast} 
                    />
                )}
                {view === 'reports' && (
                    <Reports 
                        setSelectedStockOutId={(id) => { setSelectedStockOutId(id); setOriginView('reports'); setView('stock_out_detail'); }}
                        setSelectedDepartmentId={(id) => { setSelectedDepartmentId(id); setOriginView('reports'); setView('department_detail'); }}
                        showToast={showToast}
                    />
                )}
                {view === 'department_detail' && (
                    <DepartmentDetail 
                        departmentId={selectedDepartmentId} 
                        departments={departments}
                        setView={(v) => setView(v)} 
                        backView={originView || 'departments'}
                        setSelectedStockOutId={(id) => { setSelectedStockOutId(id); setOriginView('department_detail'); setView('stock_out_detail'); }}
                        showToast={showToast} 
                    />
                )}
                {view === 'product_detail' && (
                    <ProductDetail 
                        productId={selectedProductId} 
                        products={products} 
                        setView={(v) => setView(v)} 
                        backView={originView || 'inventory'}
                        setSelectedDepartmentId={setSelectedDepartmentId} 
                        setSelectedStockOutId={setSelectedStockOutId} 
                        showToast={showToast} 
                        fetchData={fetchData} 
                    />
                )}
            </div>
            
            {toast && (
                <div className="toast" style={{borderLeftColor: toast.type === 'error' ? 'var(--red)' : 'var(--primary)'}}>
                    {toast.message}
                </div>
            )}
            
            {loading && <div style={{position: 'fixed', top: 0, left: 0, right: 0, bottom: 0, background: 'rgba(255,255,255,0.7)', display: 'flex', alignItems: 'center', justifyContent: 'center', zIndex: 9999}}>Yuklanmoqda...</div>}
        </div>
    );
};

// --- Entry Point ---

const root = ReactDOM.createRoot(document.getElementById('root'));
root.render(<App />);
