/*---------------------------------------------------------------------
**   Programmer:           KLP / Microsoft Copilot
**   Release date:         1 December 2026
**   12d Model:            V15
**   Version:              2.0.0
**   Macro Name:           Polygon_Difference.4dm
**   Type:                 SOURCE
**
**   Brief description: Creates Polygon A minus one or more Source_Box cutters.
**
**---------------------------------------------------------------------
**   Description:
**   Polygon A is one base boundary. Polygon B is selected using a
**   Source_Box and may contain one or more cutters; selected cutters
**   are treated collectively as the subtraction region. Inputs are
**   closed Super strings containing lines or arcs, native Circles, or
**   any supported combination. Curves are linearised for planar
**   topology processing. Topology collections are dynamic and have no
**   arbitrary vertex or topology count caps.
**
**   Known limitation: output containing holes is not supported.
**---------------------------------------------------------------------
**   Update/Modification
**
**  This macro may be reproduced, modified and used without restriction.
**  The author grants all users Unlimited Use of the source code and any
**  associated files, for no fee. Unlimited Use includes compiling, running,
**  and modifying the code for individual or integrated purposes.
**  The author also grants 12d Solutions Pty Ltd and other users permission
**  to incorporate this macro, in whole or in part, into other macros or programs.
**---------------------------------------------------------------------
*/
#define DEBUG_FILE       0
#define ECHO_DEBUG_FILE  0
#define ECHO_LINE_NO     0
#define BUILD "15"

// ----------------------------- INCLUDES -----------------------------
#include "standard_library.h"
#include "size_of.h"

/*global variables*/
{
    Real PD_NODE_TOL       = 0.001;
    Real PD_LINEAR_TOL     = 0.001;
    Real PD_MAX_ARC_STEP   = 0.08726646259971647; // 5 degrees
    Real PD_NUMERIC_EPS    = 1.0e-10;
    Real PD_MIN_FACE_AREA  = 1.0e-8;

    Dynamic_Real    pd_ax;
    Dynamic_Real    pd_ay;
    // All cutting-polygon coordinates are stored in one flat collection.
    Dynamic_Real    pd_bx;
    Dynamic_Real    pd_by;
    Dynamic_Integer pd_b_start;
    Dynamic_Integer pd_b_count;
    Dynamic_Integer pd_b_open_a;
    Dynamic_Integer pd_b_link_from;
    Dynamic_Integer pd_b_link_to;

    Dynamic_Real    pd_sx1;
    Dynamic_Real    pd_sy1;
    Dynamic_Real    pd_sx2;
    Dynamic_Real    pd_sy2;
    Dynamic_Integer pd_ssource;

    Dynamic_Integer pd_split_segment;
    Dynamic_Real    pd_split_t;

    Dynamic_Real    pd_node_x;
    Dynamic_Real    pd_node_y;

    Dynamic_Integer pd_edge_a;
    Dynamic_Integer pd_edge_b;

    Dynamic_Integer pd_he_from;
    Dynamic_Integer pd_he_to;
    Dynamic_Integer pd_he_twin;
    Dynamic_Integer pd_he_used;

    Dynamic_Integer pd_face_nodes;
    Dynamic_Integer pd_face_start;
    Dynamic_Integer pd_face_count;
    Dynamic_Real    pd_face_area;
    Dynamic_Integer pd_face_keep;

    Integer pd_boundary_contact = 0;
}

Integer pd_real_count(Dynamic_Real &items)
{
    Integer n = 0;
    Get_number_of_items(items,n);
    return(n);
}

Integer pd_integer_count(Dynamic_Integer &items)
{
    Integer n = 0;
    Get_number_of_items(items,n);
    return(n);
}

Real pd_real_item(Dynamic_Real &items,Integer index)
{
    Real value = 0.0;
    Get_item(items,index,value);
    return(value);
}

Integer pd_integer_item(Dynamic_Integer &items,Integer index)
{
    Integer value = 0;
    Get_item(items,index,value);
    return(value);
}

Real pd_cross(Real ax,Real ay,Real bx,Real by)
{
    return(ax*by-ay*bx);
}

Real pd_distance2(Real ax,Real ay,Real bx,Real by)
{
    Real dx = ax-bx;
    Real dy = ay-by;
    return(dx*dx+dy*dy);
}

Real pd_clamp01(Real value)
{
    if(value < 0.0) return(0.0);
    if(value > 1.0) return(1.0);
    return(value);
}

void pd_reset_storage()
{
    Null(pd_ax); Null(pd_ay); Null(pd_bx); Null(pd_by);
    Null(pd_b_start); Null(pd_b_count);
    Null(pd_b_open_a);
    Null(pd_b_link_from); Null(pd_b_link_to);
    Null(pd_sx1); Null(pd_sy1); Null(pd_sx2); Null(pd_sy2);
    Null(pd_ssource);
    Null(pd_split_segment); Null(pd_split_t);
    Null(pd_node_x); Null(pd_node_y);
    Null(pd_edge_a); Null(pd_edge_b);
    Null(pd_he_from); Null(pd_he_to); Null(pd_he_twin); Null(pd_he_used);
    Null(pd_face_nodes); Null(pd_face_start); Null(pd_face_count);
    Null(pd_face_area); Null(pd_face_keep);
    pd_boundary_contact = 0;
}

Integer pd_append_point_unique(Dynamic_Real &xs,Dynamic_Real &ys,
                               Real x,Real y,Real tolerance)
{
    Integer n = pd_real_count(xs);
    if(n > 0)
    {
        Real lx = pd_real_item(xs,n);
        Real ly = pd_real_item(ys,n);
        if(pd_distance2(lx,ly,x,y) <= tolerance*tolerance) return(0);
    }
    if(Append(x,xs) != 0) return(-1);
    if(Append(y,ys) != 0) return(-1);
    return(0);
}

Integer pd_remove_duplicate_closure(Dynamic_Real &xs,Dynamic_Real &ys)
{
    Integer n = pd_real_count(xs);
    if(n < 2) return(0);

    Real x1 = pd_real_item(xs,1);
    Real y1 = pd_real_item(ys,1);
    Real xn = pd_real_item(xs,n);
    Real yn = pd_real_item(ys,n);
    if(pd_distance2(x1,y1,xn,yn) > PD_NODE_TOL*PD_NODE_TOL) return(0);

    Dynamic_Real tx;
    Dynamic_Real ty;
    Integer i;
    for(i=1;i<n;i=i+1)
    {
        if(Append(pd_real_item(xs,i),tx) != 0)
        {
            Null(tx);
            Null(ty);
            return(-1);
        }
        if(Append(pd_real_item(ys,i),ty) != 0)
        {
            Null(tx);
            Null(ty);
            return(-1);
        }
    }
    Null(xs);
    Null(ys);
    if(Append(tx,xs) != 0)
    {
        Null(xs);
        Null(ys);
        Null(tx);
        Null(ty);
        return(-1);
    }
    if(Append(ty,ys) != 0)
    {
        Null(xs);
        Null(ys);
        Null(tx);
        Null(ty);
        return(-1);
    }
    Null(tx);
    Null(ty);
    return(0);
}

Integer pd_append_arc_points(Arc arc,Dynamic_Real &xs,Dynamic_Real &ys)
{
    Point centre = Get_centre(arc);
    Point start  = Get_start(arc);
    Point end    = Get_end(arc);
    Real radius  = Get_radius(arc);
    Real rabs    = Absolute(radius);

    if(rabs <= PD_NUMERIC_EPS) return(-1);

    Real cx = Get_x(centre);
    Real cy = Get_y(centre);
    Real sx = Get_x(start);
    Real sy = Get_y(start);
    Real ex = Get_x(end);
    Real ey = Get_y(end);

    Real a0 = Atan2(sy-cy,sx-cx);
    Real a1 = Atan2(ey-cy,ex-cx);
    Real sweep = a1-a0;
    Real two_pi = 2.0*Pi();

    if(radius > 0.0)
    {
        while(sweep >= 0.0) sweep = sweep-two_pi;
    }
    else
    {
        while(sweep <= 0.0) sweep = sweep+two_pi;
    }

    // Use the smaller of the 5-degree cap and the step meeting the sagitta tolerance.
    Real step = PD_MAX_ARC_STEP;
    Real ratio = 1.0-PD_LINEAR_TOL/rabs;
    if(ratio < -1.0) ratio = -1.0;
    if(ratio >  1.0) ratio =  1.0;
    Real chord_step = 2.0*Acos(ratio);
    if(chord_step > PD_NUMERIC_EPS && chord_step < step) step = chord_step;

    Integer pieces = Ceil(Absolute(sweep)/step);
    if(pieces < 1) pieces = 1;

    Integer i;
    for(i=0;i<=pieces;i=i+1)
    {
        Real x;
        Real y;
        if(i == 0)
        {
            x = sx;
            y = sy;
        }
        else if(i == pieces)
        {
            x = ex;
            y = ey;
        }
        else
        {
            Real angle = a0+sweep*i/pieces;
            x = cx+rabs*Cos(angle);
            y = cy+rabs*Sin(angle);
        }
        if(pd_append_point_unique(xs,ys,x,y,PD_NODE_TOL*0.1) != 0) return(-1);
    }
    return(0);
}

Integer pd_append_circle_points(Real cx,Real cy,Real radius,
                                Dynamic_Real &xs,Dynamic_Real &ys)
{
    Real rabs = Absolute(radius);
    if(rabs <= PD_NUMERIC_EPS) return(-1);

    // Store unique cyclic vertices; closing the output string adds no duplicate point.
    // Use the smaller of the 5-degree cap and the step meeting the sagitta tolerance.
    Real step = PD_MAX_ARC_STEP;
    Real ratio = 1.0-PD_LINEAR_TOL/rabs;
    if(ratio < -1.0) ratio = -1.0;
    if(ratio >  1.0) ratio =  1.0;
    Real chord_step = 2.0*Acos(ratio);
    if(chord_step > PD_NUMERIC_EPS && chord_step < step) step = chord_step;

    Real two_pi = 2.0*Pi();
    Integer pieces = Ceil(two_pi/step);
    if(pieces < 3) pieces = 3;

    Integer i;
    for(i=0;i<pieces;i=i+1)
    {
        Real angle = two_pi*i/pieces;
        Real x = cx+rabs*Cos(angle);
        Real y = cy+rabs*Sin(angle);
        if(pd_append_point_unique(xs,ys,x,y,PD_NODE_TOL*0.1) != 0) return(-1);
    }
    return(0);
}

Integer pd_extract_polygon(Element polygon,Dynamic_Real &xs,Dynamic_Real &ys,Text &error)
{
    Null(xs);
    Null(ys);

    Real circle_x = 0.0;
    Real circle_y = 0.0;
    Real circle_z = 0.0;
    Real circle_radius = 0.0;
    if(Get_circle_data(polygon,circle_x,circle_y,circle_z,circle_radius) == 0)
    {
        if(pd_append_circle_points(circle_x,circle_y,circle_radius,xs,ys) != 0)
        {
            error = "The selected Circle has an invalid radius or could not be linearised.";
            return(-1);
        }
    }
    else
    {
        Integer closed = 0;
        if(String_closed(polygon,closed) != 0 || closed == 0)
        {
            error = "The selected Super string is not closed.";
            return(-1);
        }

        Integer nsegments = 0;
        if(Get_segments(polygon,nsegments) != 0 || nsegments < 3)
        {
            error = "The Super string has insufficient or unreadable segments.";
            return(-1);
        }

        Integer i;
        for(i=1;i<=nsegments;i=i+1)
        {
            Segment segment;
            if(Get_segment(polygon,i,segment) != 0)
            {
                error = "A Super string segment could not be read.";
                return(-1);
            }

            Line line;
            Arc arc;
            if(Get_line(segment,line) == 0)
            {
                Point p0 = Get_start(line);
                Point p1 = Get_end(line);
                if(pd_append_point_unique(xs,ys,Get_x(p0),Get_y(p0),PD_NODE_TOL*0.1) != 0)
                {
                    error = "A boundary vertex could not be stored.";
                    return(-1);
                }
                if(pd_append_point_unique(xs,ys,Get_x(p1),Get_y(p1),PD_NODE_TOL*0.1) != 0)
                {
                    error = "A boundary vertex could not be stored.";
                    return(-1);
                }
            }
            else if(Get_arc(segment,arc) == 0)
            {
                if(pd_append_arc_points(arc,xs,ys) != 0)
                {
                    error = "An arc segment could not be linearised.";
                    return(-1);
                }
            }
            else
            {
                error = "Supported inputs are closed Super strings with lines or arcs, or native Circles.";
                return(-1);
            }
        }
    }

    if(pd_remove_duplicate_closure(xs,ys) != 0)
    {
        error = "The boundary vertex collection could not be finalised.";
        return(-1);
    }

    if(pd_real_count(xs) < 3)
    {
        error = "The input boundary has fewer than three distinct XY vertices.";
        return(-1);
    }
    return(0);
}

Real pd_polygon_area(Dynamic_Real &xs,Dynamic_Real &ys)
{
    Integer n = pd_real_count(xs);
    Integer i;
    Real area2 = 0.0;
    for(i=1;i<=n;i=i+1)
    {
        Integer j = i+1;
        if(j > n) j = 1;
        area2 = area2+pd_real_item(xs,i)*pd_real_item(ys,j)
                     -pd_real_item(xs,j)*pd_real_item(ys,i);
    }
    return(0.5*area2);
}

Integer pd_point_on_segment(Real px,Real py,Real ax,Real ay,Real bx,Real by,Real tolerance)
{
    Real dx = bx-ax;
    Real dy = by-ay;
    Real length2 = dx*dx+dy*dy;
    if(length2 <= PD_NUMERIC_EPS) return(pd_distance2(px,py,ax,ay) <= tolerance*tolerance);

    Real cross = Absolute(pd_cross(px-ax,py-ay,dx,dy));
    if(cross > tolerance*Sqrt(length2)) return(0);

    Real dot = (px-ax)*dx+(py-ay)*dy;
    if(dot < -tolerance*Sqrt(length2)) return(0);
    if(dot > length2+tolerance*Sqrt(length2)) return(0);
    return(1);
}

Integer pd_point_in_polygon(Real x,Real y,Dynamic_Real &xs,Dynamic_Real &ys)
{
    Integer n = pd_real_count(xs);
    Integer inside = 0;
    Integer i;
    Integer j = n;
    for(i=1;i<=n;i=i+1)
    {
        Real xi = pd_real_item(xs,i);
        Real yi = pd_real_item(ys,i);
        Real xj = pd_real_item(xs,j);
        Real yj = pd_real_item(ys,j);

        if(pd_point_on_segment(x,y,xj,yj,xi,yi,PD_NODE_TOL*0.001) != 0) return(2);

        if((yi > y && yj <= y) || (yj > y && yi <= y))
        {
            Real xcross = xi+(y-yi)*(xj-xi)/(yj-yi);
            if(xcross > x) inside = 1-inside;
        }
        j = i;
    }
    return(inside);
}

Integer pd_point_in_polygon_range(Real x,Real y,
                                  Dynamic_Real &xs,Dynamic_Real &ys,
                                  Integer start,Integer count)
{
    if(count < 3) return(0);

    Integer inside = 0;
    Integer i;
    Integer j = count;
    for(i=1;i<=count;i=i+1)
    {
        Integer ii = start+i-1;
        Integer jj = start+j-1;
        Real xi = pd_real_item(xs,ii);
        Real yi = pd_real_item(ys,ii);
        Real xj = pd_real_item(xs,jj);
        Real yj = pd_real_item(ys,jj);

        if(pd_point_on_segment(x,y,xj,yj,xi,yi,PD_NODE_TOL*0.001) != 0) return(2);

        if((yi > y && yj <= y) || (yj > y && yi <= y))
        {
            Real xcross = xi+(y-yi)*(xj-xi)/(yj-yi);
            if(xcross > x) inside = 1-inside;
        }
        j = i;
    }
    return(inside);
}

Integer pd_point_in_any_b(Real x,Real y)
{
    Integer cutter_count = pd_integer_count(pd_b_start);
    Integer on_boundary = 0;
    Integer i;
    for(i=1;i<=cutter_count;i=i+1)
    {
        Integer status = pd_point_in_polygon_range(x,y,pd_bx,pd_by,
                                                   pd_integer_item(pd_b_start,i),
                                                   pd_integer_item(pd_b_count,i));
        if(status == 1) return(1);
        if(status == 2) on_boundary = 1;
    }
    if(on_boundary != 0) return(2);
    return(0);
}

Integer pd_a_relation_to_cutter(Integer cutter_index)
{
    Integer start = pd_integer_item(pd_b_start,cutter_index);
    Integer count = pd_integer_item(pd_b_count,cutter_index);
    Integer n = pd_real_count(pd_ax);
    Integer i;
    for(i=1;i<=n;i=i+1)
    {
        Integer status = pd_point_in_polygon_range(pd_real_item(pd_ax,i),
                                                   pd_real_item(pd_ay,i),
                                                   pd_bx,pd_by,start,count);
        if(status != 2) return(status);
    }
    return(2);
}

Integer pd_cutter_has_vertex_in_a(Integer cutter_index)
{
    Integer start = pd_integer_item(pd_b_start,cutter_index);
    Integer count = pd_integer_item(pd_b_count,cutter_index);
    Integer i;
    for(i=1;i<=count;i=i+1)
    {
        if(pd_point_in_polygon(pd_real_item(pd_bx,start+i-1),
                               pd_real_item(pd_by,start+i-1),
                               pd_ax,pd_ay) == 1) return(1);
    }
    return(0);
}

Integer pd_cutters_have_interior_overlap(Integer first_cutter,Integer second_cutter)
{
    Integer first_start = pd_integer_item(pd_b_start,first_cutter);
    Integer first_count = pd_integer_item(pd_b_count,first_cutter);
    Integer second_start = pd_integer_item(pd_b_start,second_cutter);
    Integer second_count = pd_integer_item(pd_b_count,second_cutter);
    Integer i;

    for(i=1;i<=first_count;i=i+1)
    {
        if(pd_point_in_polygon_range(pd_real_item(pd_bx,first_start+i-1),
                                     pd_real_item(pd_by,first_start+i-1),
                                     pd_bx,pd_by,second_start,second_count) == 1) return(1);
    }
    for(i=1;i<=second_count;i=i+1)
    {
        if(pd_point_in_polygon_range(pd_real_item(pd_bx,second_start+i-1),
                                     pd_real_item(pd_by,second_start+i-1),
                                     pd_bx,pd_by,first_start,first_count) == 1) return(1);
    }
    return(0);
}

Integer pd_cutter_link_exists(Integer first_cutter,Integer second_cutter)
{
    Integer n = pd_integer_count(pd_b_link_from);
    Integer i;
    for(i=1;i<=n;i=i+1)
    {
        Integer a = pd_integer_item(pd_b_link_from,i);
        Integer b = pd_integer_item(pd_b_link_to,i);
        if((a == first_cutter && b == second_cutter) ||
           (a == second_cutter && b == first_cutter)) return(1);
    }
    return(0);
}

Integer pd_add_cutter_link(Integer first_cutter,Integer second_cutter)
{
    if(first_cutter == second_cutter) return(0);
    if(pd_cutter_link_exists(first_cutter,second_cutter) != 0) return(0);
    if(Append(first_cutter,pd_b_link_from) != 0) return(-1);
    if(Append(second_cutter,pd_b_link_to) != 0) return(-1);
    return(0);
}

Integer pd_link_overlapping_cutters()
{
    Integer cutter_count = pd_integer_count(pd_b_start);
    Integer i;
    for(i=1;i<=cutter_count;i=i+1)
    {
        Integer j;
        for(j=i+1;j<=cutter_count;j=j+1)
        {
            if(pd_cutter_link_exists(i,j) == 0 &&
               pd_cutters_have_interior_overlap(i,j) != 0)
            {
                if(pd_add_cutter_link(i,j) != 0) return(-1);
            }
        }
    }
    return(0);
}

void pd_refresh_cutter_open_flags()
{
    Integer cutter_count = pd_integer_count(pd_b_start);
    Integer cutter;
    for(cutter=1;cutter<=cutter_count;cutter=cutter+1)
    {
        Integer has_inside = 0;
        Integer has_outside = 0;
        Integer start = pd_integer_item(pd_b_start,cutter);
        Integer count = pd_integer_item(pd_b_count,cutter);
        Integer i;
        for(i=1;i<=count;i=i+1)
        {
            Integer status = pd_point_in_polygon(pd_real_item(pd_bx,start+i-1),
                                                 pd_real_item(pd_by,start+i-1),
                                                 pd_ax,pd_ay);
            if(status == 1) has_inside = 1;
            if(status == 0) has_outside = 1;
        }
        if(has_inside != 0 && has_outside != 0)
            Set_item(pd_b_open_a,cutter,1);
    }
}

Real pd_parameter_on_segment(Real px,Real py,Real ax,Real ay,Real bx,Real by)
{
    Real dx = bx-ax;
    Real dy = by-ay;
    Real d2 = dx*dx+dy*dy;
    if(d2 <= PD_NUMERIC_EPS) return(0.0);
    return(((px-ax)*dx+(py-ay)*dy)/d2);
}

Integer pd_segment_hit(Real ax,Real ay,Real bx,Real by,
                       Real cx,Real cy,Real dx,Real dy,
                       Real &ta0,Real &ta1,Real &tb0,Real &tb1)
{
    Real rx = bx-ax;
    Real ry = by-ay;
    Real sx = dx-cx;
    Real sy = dy-cy;
    Real qx = cx-ax;
    Real qy = cy-ay;
    Real rr = rx*rx+ry*ry;
    Real ss = sx*sx+sy*sy;
    if(rr <= PD_NUMERIC_EPS || ss <= PD_NUMERIC_EPS) return(0);

    Real denominator = pd_cross(rx,ry,sx,sy);
    Real scale = Sqrt(rr*ss)+1.0;
    if(Absolute(denominator) > PD_NUMERIC_EPS*scale)
    {
        Real ta = pd_cross(qx,qy,sx,sy)/denominator;
        Real tb = pd_cross(qx,qy,rx,ry)/denominator;
        Real ta_tolerance = PD_NODE_TOL/Sqrt(rr);
        Real tb_tolerance = PD_NODE_TOL/Sqrt(ss);
        if(ta < -ta_tolerance || ta > 1.0+ta_tolerance ||
           tb < -tb_tolerance || tb > 1.0+tb_tolerance) return(0);
        ta0 = pd_clamp01(ta);
        ta1 = ta0;
        tb0 = pd_clamp01(tb);
        tb1 = tb0;
        return(1);
    }

    if(Absolute(pd_cross(qx,qy,rx,ry)) > PD_NODE_TOL*Sqrt(rr)) return(0);

    Real t0 = pd_parameter_on_segment(cx,cy,ax,ay,bx,by);
    Real t1 = pd_parameter_on_segment(dx,dy,ax,ay,bx,by);
    Real lo = t0;
    Real hi = t1;
    if(lo > hi)
    {
        Real swap = lo;
        lo = hi;
        hi = swap;
    }
    if(lo < 0.0) lo = 0.0;
    if(hi > 1.0) hi = 1.0;
    Real ta_tolerance = PD_NODE_TOL/Sqrt(rr);
    if(hi < lo-ta_tolerance) return(0);

    Real px0 = ax+(bx-ax)*lo;
    Real py0 = ay+(by-ay)*lo;
    Real px1 = ax+(bx-ax)*hi;
    Real py1 = ay+(by-ay)*hi;
    ta0 = pd_clamp01(lo);
    ta1 = pd_clamp01(hi);
    tb0 = pd_clamp01(pd_parameter_on_segment(px0,py0,cx,cy,dx,dy));
    tb1 = pd_clamp01(pd_parameter_on_segment(px1,py1,cx,cy,dx,dy));

    if(Absolute(hi-lo) <= ta_tolerance) return(1);
    return(2);
}

Integer pd_validate_simple_polygon(Dynamic_Real &xs,Dynamic_Real &ys,Text &error)
{
    Integer n = pd_real_count(xs);
    if(n < 3)
    {
        error = "The boundary has fewer than three vertices.";
        return(-1);
    }

    if(Absolute(pd_polygon_area(xs,ys)) <= PD_MIN_FACE_AREA)
    {
        error = "The boundary is degenerate or has negligible area.";
        return(-1);
    }

    Integer i;
    for(i=1;i<=n;i=i+1)
    {
        Integer i2 = i+1;
        if(i2 > n) i2 = 1;
        Real ax = pd_real_item(xs,i);
        Real ay = pd_real_item(ys,i);
        Real bx = pd_real_item(xs,i2);
        Real by = pd_real_item(ys,i2);
        if(pd_distance2(ax,ay,bx,by) <= PD_NODE_TOL*PD_NODE_TOL)
        {
            error = "The boundary contains a zero-length segment.";
            return(-1);
        }

        Integer j;
        for(j=i+1;j<=n;j=j+1)
        {
            Integer j2 = j+1;
            if(j2 > n) j2 = 1;
            Integer adjacent = 0;
            if(j == i+1) adjacent = 1;
            if(i == 1 && j == n) adjacent = 1;

            Real ta0=0.0,ta1=0.0,tb0=0.0,tb1=0.0;
            Integer hit = pd_segment_hit(ax,ay,bx,by,
                                         pd_real_item(xs,j),pd_real_item(ys,j),
                                         pd_real_item(xs,j2),pd_real_item(ys,j2),
                                         ta0,ta1,tb0,tb1);
            if((adjacent == 0 && hit != 0) || (adjacent != 0 && hit == 2))
            {
                error = "The boundary is self-intersecting or self-overlapping.";
                return(-1);
            }
        }
    }
    return(0);
}

void pd_add_polygon_segments(Dynamic_Real &xs,Dynamic_Real &ys,Integer source)
{
    Integer n = pd_real_count(xs);
    Integer i;
    for(i=1;i<=n;i=i+1)
    {
        Integer j = i+1;
        if(j > n) j = 1;
        Append(pd_real_item(xs,i),pd_sx1);
        Append(pd_real_item(ys,i),pd_sy1);
        Append(pd_real_item(xs,j),pd_sx2);
        Append(pd_real_item(ys,j),pd_sy2);
        Append(source,pd_ssource);
    }
}

void pd_add_split(Integer segment,Real t)
{
    Append(segment,pd_split_segment);
    Append(pd_clamp01(t),pd_split_t);
}

Integer pd_node_boundary_intersections()
{
    Integer nsegments = pd_real_count(pd_sx1);
    Integer i;
    for(i=1;i<=nsegments;i=i+1)
    {
        pd_add_split(i,0.0);
        pd_add_split(i,1.0);
    }

    for(i=1;i<=nsegments;i=i+1)
    {
        Integer j;
        for(j=i+1;j<=nsegments;j=j+1)
        {
            Integer source_i = pd_integer_item(pd_ssource,i);
            Integer source_j = pd_integer_item(pd_ssource,j);
            if(source_i == source_j) continue;

            Real ta0=0.0,ta1=0.0,tb0=0.0,tb1=0.0;
            Integer hit = pd_segment_hit(pd_real_item(pd_sx1,i),pd_real_item(pd_sy1,i),
                                         pd_real_item(pd_sx2,i),pd_real_item(pd_sy2,i),
                                         pd_real_item(pd_sx1,j),pd_real_item(pd_sy1,j),
                                         pd_real_item(pd_sx2,j),pd_real_item(pd_sy2,j),
                                         ta0,ta1,tb0,tb1);
            if(hit == 0) continue;

            pd_add_split(i,ta0);
            pd_add_split(j,tb0);
            if(hit == 2)
            {
                pd_add_split(i,ta1);
                pd_add_split(j,tb1);
            }

            Real alen = Sqrt(pd_distance2(pd_real_item(pd_sx1,i),pd_real_item(pd_sy1,i),
                                           pd_real_item(pd_sx2,i),pd_real_item(pd_sy2,i)));
            Real blen = Sqrt(pd_distance2(pd_real_item(pd_sx1,j),pd_real_item(pd_sy1,j),
                                           pd_real_item(pd_sx2,j),pd_real_item(pd_sy2,j)));
            Real atol = PD_NODE_TOL/alen;
            Real btol = PD_NODE_TOL/blen;
            Integer proper = 0;
            if(hit == 1 && ta0 > atol && ta0 < 1.0-atol &&
                           tb0 > btol && tb0 < 1.0-btol) proper = 1;

            Integer cutter_index = 0;
            if(source_i == 1 && source_j > 1) cutter_index = source_j-1;
            if(source_j == 1 && source_i > 1) cutter_index = source_i-1;

            if(cutter_index > 0)
            {
                pd_boundary_contact = 1;
                if(hit == 2)
                {
                    Set_item(pd_b_open_a,cutter_index,1);
                }
                if(proper != 0)
                {
                    Set_item(pd_b_open_a,cutter_index,1);
                }
            }
            else if(source_i > 1 && source_j > 1 && (hit == 2 || proper != 0))
            {
                if(pd_add_cutter_link(source_i-1,source_j-1) != 0) return(-1);
            }
        }
    }
    return(0);
}

Integer pd_get_or_create_node(Real x,Real y)
{
    Integer n = pd_real_count(pd_node_x);
    Integer i;
    for(i=1;i<=n;i=i+1)
    {
        if(pd_distance2(x,y,pd_real_item(pd_node_x,i),pd_real_item(pd_node_y,i))
           <= PD_NODE_TOL*PD_NODE_TOL) return(i);
    }
    Append(x,pd_node_x);
    Append(y,pd_node_y);
    return(n+1);
}

Integer pd_edge_exists(Integer a,Integer b)
{
    Integer n = pd_integer_count(pd_edge_a);
    Integer i;
    for(i=1;i<=n;i=i+1)
    {
        Integer ea = pd_integer_item(pd_edge_a,i);
        Integer eb = pd_integer_item(pd_edge_b,i);
        if((ea == a && eb == b) || (ea == b && eb == a)) return(1);
    }
    return(0);
}

Integer pd_add_noded_edge(Real x1,Real y1,Real x2,Real y2)
{
    if(pd_distance2(x1,y1,x2,y2) <= PD_NODE_TOL*PD_NODE_TOL) return(0);
    Integer a = pd_get_or_create_node(x1,y1);
    Integer b = pd_get_or_create_node(x2,y2);
    if(a == b || pd_edge_exists(a,b) != 0) return(0);
    Append(a,pd_edge_a);
    Append(b,pd_edge_b);
    return(0);
}

Integer pd_build_noded_edges()
{
    Integer nsegments = pd_real_count(pd_sx1);
    Integer nsplit = pd_integer_count(pd_split_segment);
    Integer segment;

    for(segment=1;segment<=nsegments;segment=segment+1)
    {
        Real_Multiset locations;
        Integer k;
        for(k=1;k<=nsplit;k=k+1)
        {
            if(pd_integer_item(pd_split_segment,k) == segment)
            {
                if(Container_insert_key(locations,pd_real_item(pd_split_t,k)) < 0)
                {
                    Container_clear(locations);
                    return(-1);
                }
            }
        }

        Integer range = -1;
        Integer rc = Container_range_begin(locations,range);
        if(rc != 0)
        {
            Container_range_remove(locations,range);
            Container_clear(locations);
            return(-1);
        }

        Real seg_length = Sqrt(pd_distance2(pd_real_item(pd_sx1,segment),pd_real_item(pd_sy1,segment),
                                             pd_real_item(pd_sx2,segment),pd_real_item(pd_sy2,segment)));
        Real parameter_tolerance = PD_NODE_TOL/seg_length;
        Real previous = 0.0;
        Real current = 0.0;
        Integer have_previous = 0;
        while(rc == 0)
        {
            if(Container_get_key(locations,range,current) != 0)
            {
                Container_range_remove(locations,range);
                Container_clear(locations);
                return(-1);
            }

            if(have_previous == 0)
            {
                previous = current;
                have_previous = 1;
            }
            else if(Absolute(current-previous) > parameter_tolerance)
            {
                Real ax = pd_real_item(pd_sx1,segment);
                Real ay = pd_real_item(pd_sy1,segment);
                Real bx = pd_real_item(pd_sx2,segment);
                Real by = pd_real_item(pd_sy2,segment);
                Real x1 = ax+(bx-ax)*previous;
                Real y1 = ay+(by-ay)*previous;
                Real x2 = ax+(bx-ax)*current;
                Real y2 = ay+(by-ay)*current;
                pd_add_noded_edge(x1,y1,x2,y2);
                previous = current;
            }
            rc = Container_range_next(locations,range);
        }
        Container_range_remove(locations,range);
        Container_clear(locations);
    }
    return(0);
}

void pd_build_halfedges()
{
    Integer nedges = pd_integer_count(pd_edge_a);
    Integer i;
    for(i=1;i<=nedges;i=i+1)
    {
        Integer a = pd_integer_item(pd_edge_a,i);
        Integer b = pd_integer_item(pd_edge_b,i);
        Integer h1 = pd_integer_count(pd_he_from)+1;
        Integer h2 = h1+1;

        Append(a,pd_he_from); Append(b,pd_he_to);
        Append(h2,pd_he_twin); Append(0,pd_he_used);

        Append(b,pd_he_from); Append(a,pd_he_to);
        Append(h1,pd_he_twin); Append(0,pd_he_used);
    }
}

Real pd_normal_angle(Real angle)
{
    Real two_pi = 2.0*Pi();
    while(angle < 0.0) angle = angle+two_pi;
    while(angle >= two_pi) angle = angle-two_pi;
    return(angle);
}

Integer pd_next_halfedge(Integer current)
{
    Integer from_node = pd_integer_item(pd_he_from,current);
    Integer at_node   = pd_integer_item(pd_he_to,current);
    Real fx = pd_real_item(pd_node_x,from_node);
    Real fy = pd_real_item(pd_node_y,from_node);
    Real ax = pd_real_item(pd_node_x,at_node);
    Real ay = pd_real_item(pd_node_y,at_node);
    Real reference = pd_normal_angle(Atan2(fy-ay,fx-ax));

    Integer nhalf = pd_integer_count(pd_he_from);
    Integer best = 0;
    Real best_clockwise = 1.0e30;
    Integer candidate;
    for(candidate=1;candidate<=nhalf;candidate=candidate+1)
    {
        if(pd_integer_item(pd_he_from,candidate) != at_node) continue;
        Integer to_node = pd_integer_item(pd_he_to,candidate);
        Real tx = pd_real_item(pd_node_x,to_node);
        Real ty = pd_real_item(pd_node_y,to_node);
        Real angle = pd_normal_angle(Atan2(ty-ay,tx-ax));
        Real clockwise = reference-angle;
        while(clockwise <= PD_NUMERIC_EPS) clockwise = clockwise+2.0*Pi();
        if(clockwise < best_clockwise)
        {
            best_clockwise = clockwise;
            best = candidate;
        }
    }
    return(best);
}

Real pd_ring_area(Dynamic_Integer &ring)
{
    Integer n = pd_integer_count(ring);
    Real area2 = 0.0;
    Integer i;
    for(i=1;i<=n;i=i+1)
    {
        Integer j = i+1;
        if(j > n) j = 1;
        Integer ni = pd_integer_item(ring,i);
        Integer nj = pd_integer_item(ring,j);
        area2 = area2+pd_real_item(pd_node_x,ni)*pd_real_item(pd_node_y,nj)
                     -pd_real_item(pd_node_x,nj)*pd_real_item(pd_node_y,ni);
    }
    return(0.5*area2);
}

Integer pd_classify_ring(Dynamic_Integer &ring,Integer &inside_a,Integer &inside_b)
{
    Integer n = pd_integer_count(ring);
    if(n < 3) return(-1);

    Integer n1 = pd_integer_item(ring,1);
    Integer n2 = pd_integer_item(ring,2);
    Real x1 = pd_real_item(pd_node_x,n1);
    Real y1 = pd_real_item(pd_node_y,n1);
    Real x2 = pd_real_item(pd_node_x,n2);
    Real y2 = pd_real_item(pd_node_y,n2);
    Real dx = x2-x1;
    Real dy = y2-y1;
    Real length = Sqrt(dx*dx+dy*dy);
    if(length <= PD_NUMERIC_EPS) return(-1);

    Real offset = PD_NODE_TOL*0.05;
    Real sx = 0.5*(x1+x2)-dy*offset/length;
    Real sy = 0.5*(y1+y2)+dx*offset/length;
    inside_a = pd_point_in_polygon(sx,sy,pd_ax,pd_ay);
    inside_b = pd_point_in_any_b(sx,sy);

    if(inside_a == 2 || inside_b == 2)
    {
        offset = PD_NODE_TOL*0.005;
        sx = 0.5*(x1+x2)-dy*offset/length;
        sy = 0.5*(y1+y2)+dx*offset/length;
        inside_a = pd_point_in_polygon(sx,sy,pd_ax,pd_ay);
        inside_b = pd_point_in_any_b(sx,sy);
    }
    return(0);
}

Integer pd_trace_and_classify_faces(Integer &keep_count,Integer &overlap_found,Text &error)
{
    keep_count = 0;
    overlap_found = 0;
    Integer nhalf = pd_integer_count(pd_he_from);
    Integer start;

    for(start=1;start<=nhalf;start=start+1)
    {
        if(pd_integer_item(pd_he_used,start) != 0) continue;

        Dynamic_Integer ring;
        Integer current = start;
        Integer closed = 0;
        Integer steps = 0;

        while(steps <= nhalf)
        {
            if(current <= 0 || current > nhalf)
            {
                error = "Topology traversal reached an invalid half-edge.";
                Null(ring);
                return(-1);
            }
            if(pd_integer_item(pd_he_used,current) != 0 && current != start)
            {
                error = "Topology traversal entered an already-used half-edge.";
                Null(ring);
                return(-1);
            }

            Set_item(pd_he_used,current,1);
            if(Append(pd_integer_item(pd_he_from,current),ring) != 0)
            {
                error = "The traced face vertex collection could not be extended.";
                Null(ring);
                return(-1);
            }
            Integer next = pd_next_halfedge(current);
            if(next == start)
            {
                closed = 1;
                break;
            }
            if(next <= 0)
            {
                error = "Topology traversal could not find a continuation.";
                Null(ring);
                return(-1);
            }
            current = next;
            steps = steps+1;
        }

        if(closed == 0)
        {
            error = "Topology traversal did not close within the actual half-edge count.";
            Null(ring);
            return(-1);
        }

        if(pd_integer_count(ring) >= 3)
        {
            Real area = pd_ring_area(ring);
            if(area > PD_MIN_FACE_AREA)
            {
                Integer in_a = 0;
                Integer in_b = 0;
                if(pd_classify_ring(ring,in_a,in_b) != 0)
                {
                    error = "A traced face could not be classified.";
                    Null(ring);
                    return(-1);
                }

                if(in_a == 1 && in_b == 1) overlap_found = 1;
                Integer keep = 0;
                if(in_a == 1 && in_b == 0) keep = 1;

                Integer first = pd_integer_count(pd_face_nodes)+1;
                Append(first,pd_face_start);
                Append(pd_integer_count(ring),pd_face_count);
                Append(area,pd_face_area);
                Append(keep,pd_face_keep);
                if(Append(ring,pd_face_nodes) != 0)
                {
                    error = "The traced face could not be added to the face collection.";
                    Null(ring);
                    return(-1);
                }
                if(keep != 0) keep_count = keep_count+1;
            }
        }
        Null(ring);
    }
    return(0);
}

Integer pd_same_selected_element(Element a,Element b)
{
    Uid aid;
    Uid bid;
    Uid amid;
    Uid bmid;
    Integer same = 0;

    Model amodel;
    Model bmodel;
    Null(amodel);
    Null(bmodel);

    if(Get_id(a, aid) == 0)
    {
        if(Get_id(b, bid) == 0)
        {
            if(Get_model(a, amodel) == 0)
            {
                if(Get_model(b, bmodel) == 0)
                {
                    if(Get_id(amodel, amid) == 0)
                    {
                        if(Get_id(bmodel, bmid) == 0)
                        {
                            if(aid == bid && amid == bmid) same = 1;
                        }
                    }
                }
            }
        }
    }

    Null(amodel);
    Null(bmodel);
    return(same);
}

Integer pd_load_cutters(Element polygon_a,Dynamic_Element &cutters,
                        Integer cutter_count,Text &error)
{
    Integer i;
    for(i=1;i<=cutter_count;i=i+1)
    {
        Element cutter;
        if(Get_item(cutters,i,cutter) != 0)
        {
            error = "Cutting polygon B "+To_text(i)+" could not be retrieved.";
            return(-1);
        }

        if(pd_same_selected_element(polygon_a,cutter) != 0)
        {
            Null(cutter);
            error = "Polygon A is also selected as cutting polygon B "+To_text(i)+".";
            return(-1);
        }

        Integer previous_index;
        for(previous_index=1;previous_index<i;previous_index=previous_index+1)
        {
            Element previous;
            if(Get_item(cutters,previous_index,previous) != 0)
            {
                Null(cutter);
                error = "A previous cutting polygon could not be retrieved for duplicate checking.";
                return(-1);
            }
            Integer duplicate = pd_same_selected_element(previous,cutter);
            Null(previous);
            if(duplicate != 0)
            {
                Null(cutter);
                error = "Cutting polygon B "+To_text(i)+" duplicates an earlier selection.";
                return(-1);
            }
        }

        Dynamic_Real xs;
        Dynamic_Real ys;
        Text cutter_error = "";
        if(pd_extract_polygon(cutter,xs,ys,cutter_error) != 0)
        {
            Null(xs);
            Null(ys);
            Null(cutter);
            error = "Cutting polygon B "+To_text(i)+": "+cutter_error;
            return(-1);
        }
        if(pd_validate_simple_polygon(xs,ys,cutter_error) != 0)
        {
            Null(xs);
            Null(ys);
            Null(cutter);
            error = "Cutting polygon B "+To_text(i)+": "+cutter_error;
            return(-1);
        }

        Integer start = pd_real_count(pd_bx)+1;
        Integer count = pd_real_count(xs);
        if(Append(xs,pd_bx) != 0)
        {
            Null(xs);
            Null(ys);
            Null(cutter);
            error = "Cutting polygon B coordinates could not be stored.";
            return(-1);
        }
        if(Append(ys,pd_by) != 0)
        {
            Null(xs);
            Null(ys);
            Null(cutter);
            error = "Cutting polygon B coordinates could not be stored.";
            return(-1);
        }
        if(Append(start,pd_b_start) != 0 || Append(count,pd_b_count) != 0 ||
           Append(0,pd_b_open_a) != 0)
        {
            Null(xs);
            Null(ys);
            Null(cutter);
            error = "Cutting polygon metadata could not be stored.";
            return(-1);
        }

        pd_add_polygon_segments(xs,ys,i+1);
        Null(xs);
        Null(ys);
        Null(cutter);
    }
    return(0);
}

Integer pd_analyse_cutter_components(Integer &empty_result,
                                     Integer &unsupported_internal,
                                     Text &error)
{
    empty_result = 0;
    unsupported_internal = 0;
    pd_refresh_cutter_open_flags();
    if(pd_link_overlapping_cutters() != 0)
    {
        error = "The cutting-polygon connectivity could not be stored.";
        return(-1);
    }

    Integer cutter_count = pd_integer_count(pd_b_start);
    Integer cutter;
    for(cutter=1;cutter<=cutter_count;cutter=cutter+1)
    {
        if(pd_a_relation_to_cutter(cutter) == 1)
        {
            empty_result = 1;
            return(0);
        }
    }

    Dynamic_Integer connected;
    for(cutter=1;cutter<=cutter_count;cutter=cutter+1)
    {
        if(Append(pd_integer_item(pd_b_open_a,cutter),connected) != 0)
        {
            Null(connected);
            error = "The cutting-polygon connectivity state could not be stored.";
            return(-1);
        }
    }

    Integer changed = 1;
    while(changed != 0)
    {
        changed = 0;
        Integer link_count = pd_integer_count(pd_b_link_from);
        Integer link;
        for(link=1;link<=link_count;link=link+1)
        {
            Integer first_cutter = pd_integer_item(pd_b_link_from,link);
            Integer second_cutter = pd_integer_item(pd_b_link_to,link);
            Integer first_state = pd_integer_item(connected,first_cutter);
            Integer second_state = pd_integer_item(connected,second_cutter);
            if(first_state != 0 && second_state == 0)
            {
                Set_item(connected,second_cutter,1);
                changed = 1;
            }
            if(second_state != 0 && first_state == 0)
            {
                Set_item(connected,first_cutter,1);
                changed = 1;
            }
        }
    }

    for(cutter=1;cutter<=cutter_count;cutter=cutter+1)
    {
        if(pd_integer_item(connected,cutter) == 0 &&
           pd_cutter_has_vertex_in_a(cutter) != 0)
        {
            unsupported_internal = 1;
            break;
        }
    }
    Null(connected);
    return(0);
}

Integer pd_discard_output_element(Element &output)
{
    if(Element_exists(output) == 0)
    {
        Null(output);
        return(0);
    }

    Integer rc = Element_delete(output);
    Null(output);
    return(rc);
}

Integer pd_cleanup_output_elements(Dynamic_Element &outputs,Integer output_count)
{
    Integer cleanup_failed = 0;
    Integer i;
    for(i=1;i<=output_count;i=i+1)
    {
        Element output;
        if(Get_item(outputs,i,output) != 0)
        {
            cleanup_failed = 1;
        }
        else if(pd_discard_output_element(output) != 0)
        {
            cleanup_failed = 1;
        }
    }
    Null(outputs);
    if(cleanup_failed != 0) return(-1);
    return(0);
}

Integer pd_fail_output_write(Dynamic_Element &outputs,Integer output_count,Text &error)
{
    Text reason = error;
    if(pd_cleanup_output_elements(outputs,output_count) != 0)
    {
        error = reason+" Cleanup was incomplete; check the output model.";
    }
    else
    {
        error = reason+" No output was created.";
    }
    return(-1);
}

Integer pd_prepare_output_element(Element seed,Integer face_index,Integer sequence,
                                  Element &result,Text &error)
{
    Integer start = pd_integer_item(pd_face_start,face_index);
    Integer count = pd_integer_item(pd_face_count,face_index);
    if(count < 3)
    {
        error = "A retained face has insufficient vertices.";
        return(-1);
    }

    Real seed_circle_x = 0.0;
    Real seed_circle_y = 0.0;
    Real seed_circle_z = 0.0;
    Real seed_circle_radius = 0.0;
    if(Get_circle_data(seed,seed_circle_x,seed_circle_y,
                      seed_circle_z,seed_circle_radius) == 0)
    {
        Integer flag1 = String_Super_Bit(ZCoord_Array)
                      | String_Super_Bit(Radius_Array);
        result = Create_super(flag1,count);
    }
    else
    {
        result = Create_super(count,seed);
    }
    if(Element_exists(result) == 0)
    {
        Null(result);
        error = "12d could not create an output Super string.";
        return(-1);
    }

    Integer i;
    for(i=1;i<=count;i=i+1)
    {
        Integer node = pd_integer_item(pd_face_nodes,start+i-1);
        Real x = pd_real_item(pd_node_x,node);
        Real y = pd_real_item(pd_node_y,node);
        if(Set_super_data(result,i,x,y,0.0,0.0,0) != 0)
        {
            if(pd_discard_output_element(result) != 0)
                error = "12d could not write an output vertex or delete the incomplete output polygon.";
            else
                error = "12d could not write an output vertex.";
            return(-1);
        }
    }

    if(String_close(result) != 0)
    {
        if(pd_discard_output_element(result) != 0)
            error = "12d could not close or delete the incomplete output polygon.";
        else
            error = "12d could not close an output polygon.";
        return(-1);
    }

    Text name = "Polygon Difference "+To_text(sequence);
    if(Set_name(result,name) != 0)
    {
        if(pd_discard_output_element(result) != 0)
            error = "12d could not name or delete the incomplete output polygon.";
        else
            error = "12d could not name an output polygon.";
        return(-1);
    }
    return(0);
}

Integer pd_write_outputs(Element seed,Model output_model,Integer keep_count,Text &error)
{
    Dynamic_Element outputs;
    Integer output_count = 0;
    Integer nfaces = pd_integer_count(pd_face_keep);
    Integer i;

    for(i=1;i<=nfaces;i=i+1)
    {
        if(pd_integer_item(pd_face_keep,i) == 0) continue;
        Element output;
        Integer next_output = output_count+1;
        if(pd_prepare_output_element(seed,i,next_output,output,error) != 0)
        {
            pd_fail_output_write(outputs,output_count,error);
            return(-1);
        }
        if(Set_item(outputs,next_output,output) != 0)
        {
            error = "The dynamic output-element collection could not be extended.";
            if(pd_discard_output_element(output) != 0)
                error = error+" The uncollected output polygon could not be deleted.";
            pd_fail_output_write(outputs,output_count,error);
            return(-1);
        }
        output_count = next_output;
        Null(output);
    }

    if(output_count != keep_count)
    {
        error = "The output count did not match the retained face count.";
        return(pd_fail_output_write(outputs,output_count,error));
    }

    if(Set_model(outputs,output_model) != 0)
    {
        error = "The output polygons could not be assigned to the selected output model.";
        return(pd_fail_output_write(outputs,output_count,error));
    }

    /* Finalise each element after model assignment, then register one grouped undo. */
    Undo_List undo_list;
    Null(undo_list);
    Integer k;
    for(k=1;k<=output_count;k=k+1)
    {
        Element created;
        if(Get_item(outputs,k,created) != 0)
        {
            error = "A created output polygon could not be retrieved for finalisation.";
            Null(undo_list);
            return(pd_fail_output_write(outputs,output_count,error));
        }
        if(Calc_extent(created) != 0)
        {
            error = "12d could not calculate the extent of a created output polygon.";
            Null(created);
            Null(undo_list);
            return(pd_fail_output_write(outputs,output_count,error));
        }
        Undo created_undo = Add_undo_add("Polygon Difference output",created);
        if(Append(created_undo,undo_list) != 0)
        {
            error = "An output polygon could not be added to the grouped undo operation.";
            Null(created);
            Null(undo_list);
            return(pd_fail_output_write(outputs,output_count,error));
        }
        Null(created);
    }
    Add_undo_list("Polygon Difference",undo_list);
    Null(undo_list);
    Null(outputs);
    /* Refresh the output model extents and redraw after all results are complete. */
    Calc_extent(output_model);
    Model_draw(output_model);
    return(output_count);
}

Integer pd_run_difference(Element polygon_a,Dynamic_Element &cutters,
                          Integer cutter_count,Model output_model,Text &message)
{
    pd_reset_storage();

    if(cutter_count <= 0)
    {
        message = "Select at least one cutting polygon B.";
        return(0);
    }

    Text error = "";
    if(pd_extract_polygon(polygon_a,pd_ax,pd_ay,error) != 0)
    {
        message = "Polygon A: "+error;
        return(-1);
    }
    if(pd_validate_simple_polygon(pd_ax,pd_ay,error) != 0)
    {
        message = "Polygon A: "+error;
        return(-1);
    }

    // Polygon A is source 1. Cutting polygons use sources 2 onward.
    pd_add_polygon_segments(pd_ax,pd_ay,1);
    if(pd_load_cutters(polygon_a,cutters,cutter_count,error) != 0)
    {
        message = error+" No output was created.";
        return(-1);
    }

    // Node A and all B boundaries in one graph so overlapping cutters act as one region.
    if(pd_node_boundary_intersections() != 0)
    {
        message = "Boundary intersection processing for the polygon difference failed.";
        return(-1);
    }

    Integer empty_result = 0;
    Integer unsupported_internal = 0;
    if(pd_analyse_cutter_components(empty_result,unsupported_internal,error) != 0)
    {
        message = error+" No output was created.";
        return(-1);
    }
    if(empty_result != 0)
    {
        message = "Polygon A is entirely inside a cutting polygon. The polygon difference is empty. No output was created.";
        return(0);
    }
    if(unsupported_internal != 0)
    {
        message = "One or more cutting polygons form an internal hole or self-touching boundary in Polygon A. Hole output is not supported by this version. No output was created.";
        return(0);
    }
    if(pd_boundary_contact == 0)
    {
        message = "Polygon A and the selected cutting polygons do not overlap. No output was created.";
        return(0);
    }

    if(pd_build_noded_edges() != 0)
    {
        message = "The polygon difference topology could not be built.";
        return(-1);
    }
    pd_build_halfedges();

    Integer keep_count = 0;
    Integer overlap_found = 0;
    if(pd_trace_and_classify_faces(keep_count,overlap_found,error) != 0)
    {
        message = error+" No output was created.";
        return(-1);
    }

    if(overlap_found == 0)
    {
        message = "Polygon A and the selected cutting polygons have no subtractable overlapping area. No output was created.";
        return(0);
    }
    if(keep_count == 0)
    {
        message = "The polygon difference is empty. No output was created.";
        return(0);
    }

    Integer written = pd_write_outputs(polygon_a,output_model,keep_count,error);
    if(written < 0)
    {
        message = error;
        return(-1);
    }

    message = "Polygon difference complete. Created "+To_text(written)+
              " output polygon(s) using "+To_text(cutter_count)+" cutting polygon(s).";
    return(written);
}

void mainPanel()
{
    Text panelName="Polygon Difference";
    Panel               panel  = Create_panel(panelName,TRUE);
    Vertical_Group      vgroup = Create_vertical_group(-1);
    Colour_Message_Box  cmbMsg = Create_colour_message_box("");

    ////////////////////////////// WIDGETS //////////////////////////////
    New_Select_Box nsb_a = Create_new_select_box("Polygon A (base boundary)",
                                                  "Select a closed Super string or Circle",
                                                  SELECT_STRING,cmbMsg);
    Source_Box sb_b = Create_source_box("Cutting polygons B (areas to remove)",cmbMsg,0);
    Model_Box mb_output = Create_model_box("Output model",cmbMsg,CHECK_MODEL_CREATE);

    ////////////////////////// BUTTON ROW //////////////////////////////
    Horizontal_Group bgroup = Create_button_group();
    Button process           = Create_button("&Process","process");
    Button finish            = Create_finish_button("Finish","Finish");
    Button help_button       = Create_help_button(panel,"Help");
    Append(process,bgroup);
    Append(finish,bgroup);
    Append(help_button,bgroup);

    /////////////////////// PANEL LAYOUT ///////////////////////////////
    Append(nsb_a,vgroup);
    Append(sb_b,vgroup);
    Append(mb_output,vgroup);
    Append(cmbMsg,vgroup);
    Append(bgroup,vgroup);
    Append(vgroup,panel);
    Show_widget(panel);

    /////////////////////// EVENT LOOP /////////////////////////////////
    Integer doit = 1;
    while(doit)
    {
        Text cmd = "", msg = "";
        Integer id;
        Wait_on_widgets(id,cmd,msg);

        switch(cmd)
        {
        case "keystroke" :
        case "set_focus"  :
        case "kill_focus" :
        {
            continue;
        }
        break;
        case "CodeShutdown" :
        {
            Set_exit_code(cmd);
        }
        break;
        }

        switch(id)
        {
        case Get_id(panel) :
        {
            if(cmd == "Panel Quit") doit = 0;
            if(cmd == "Panel About") about_panel(panel);
        }
        break;

        case Get_id(process) :
        {
            if(cmd == "process")
            {
                Element polygon_a;
                Dynamic_Element cutters;
                Model output_model;

                if(Validate(nsb_a,polygon_a) == FALSE) break;
                if(Validate(sb_b,cutters) == FALSE)
                {
                    Set_error_message(sb_b,"");
                    Null(polygon_a);
                    Null(cutters);
                    break;
                }
                Integer cutter_count = 0;
                Get_number_of_items(cutters,cutter_count);
                if(cutter_count <= 0)
                {
                    Set_error_message(sb_b,"Select at least one cutting polygon");
                    Null(polygon_a);
                    Null(cutters);
                    break;
                }
                if(Validate(mb_output,GET_MODEL_CREATE,output_model) != MODEL_EXISTS)
                {
                    Null(polygon_a);
                    Null(cutters);
                    break;
                }

                Text result_message = "";
                pd_run_difference(polygon_a,cutters,cutter_count,output_model,result_message);
                pd_reset_storage();
                Null(polygon_a);
                Null(cutters);
                Null(output_model);
                Set_data(cmbMsg,result_message);
            }
        }
        break;

        default :
        {
            if(cmd == "Finish") doit = 0;
        }
        break;
        }
    }
}

void main()
{
    mainPanel();
}
